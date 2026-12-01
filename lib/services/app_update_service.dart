import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/update_info.dart';
import 'app_update_platform.dart';

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.version,
    required this.abis,
  });

  final AppVersion version;
  final List<String> abis;
}

/// Checks GitHub Releases for newer APK versions, downloads with mirror fallback, and triggers Android install.
class AppUpdateService {
  AppUpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String repoOwner = 'JunjieChen0';
  static const String repoName = 'JJYYLesson';
  static const String fallbackVersionName = '1.3.1';
  static const int fallbackVersionCode = 10131;

  static const String releasesPageUrl =
      'https://github.com/$repoOwner/$repoName/releases';
  static const String githubApiLatestUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';

  static const List<String> downloadMirrorPrefixes = [
    '',
    'https://ghfast.top/',
    'https://gh-proxy.com/',
  ];

  static const String _keyIgnoredTag = 'ignored_update_tag_v1';
  static const String _keyLastAutoCheckMs = 'last_update_check_ms_v1';
  static const MethodChannel _channel =
      MethodChannel('com.junjie.jjyylesson/updater');

  void dispose() => _client.close();

  Future<InstalledAppInfo> getInstalledAppInfo() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getAppInfo');
      if (raw != null) {
        final vName = (raw['versionName'] as String?) ?? fallbackVersionName;
        final vCode = (raw['versionCode'] as num?)?.toInt() ?? fallbackVersionCode;
        final abis = (raw['abis'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .where((e) => e.isNotEmpty)
                .toList() ??
            const ['arm64-v8a'];
        return InstalledAppInfo(
          version: AppVersion.parse(
            vName.isNotEmpty ? vName : fallbackVersionName,
            buildOverride: vCode > 0 ? vCode : fallbackVersionCode,
          ),
          abis: abis,
        );
      }
    } on MissingPluginException {
      // Tests and Web run without Android host MethodChannel.
    } catch (_) {}

    return InstalledAppInfo(
      version: AppVersion.parse(
        fallbackVersionName,
        buildOverride: fallbackVersionCode,
      ),
      abis: const ['arm64-v8a', 'armeabi-v7a', 'x86_64'],
    );
  }

  Future<bool> canRequestPackageInstalls() async {
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ??
          true;
    } on MissingPluginException {
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> openInstallPermissionSettings() async {
    try {
      await _channel.invokeMethod<bool>('openInstallPermissionSettings');
    } on MissingPluginException {
      // No-op on unsupported platforms.
    }
  }

  Future<bool> installApk(String filePath) async {
    final result = await _channel.invokeMethod<bool>(
      'installApk',
      {'path': filePath},
    );
    return result ?? false;
  }

  Future<bool> shouldAutoCheckNow({
    Duration interval = const Duration(hours: 6),
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_keyLastAutoCheckMs) ?? 0;
    if (lastMs <= 0) return true;
    final elapsed = DateTime.now().millisecondsSinceEpoch - lastMs;
    return elapsed >= interval.inMilliseconds;
  }

  Future<void> ignoreTag(String tagName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyIgnoredTag, tagName);
  }

  Future<UpdateCheckResult> checkForUpdate({bool force = false}) async {
    final appInfo = await getInstalledAppInfo();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _keyLastAutoCheckMs,
      DateTime.now().millisecondsSinceEpoch,
    );

    final candidateUrls = [
      Uri.parse(githubApiLatestUrl),
      Uri.parse('https://ghfast.top/$githubApiLatestUrl'),
    ];

    http.Response? okResponse;
    var got404 = false;
    Object? lastError;

    for (final url in candidateUrls) {
      try {
        final resp = await _client.get(
          url,
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'JJYYSchedule-Updater/1.3',
          },
        ).timeout(const Duration(seconds: 12));

        if (resp.statusCode == 404) {
          got404 = true;
          break;
        }
        if (resp.statusCode == 200) {
          okResponse = resp;
          break;
        }
        lastError = 'GitHub 返回 HTTP ${resp.statusCode}';
      } catch (e) {
        lastError = e;
      }
    }

    if (got404) {
      return UpdateCheckResult(
        currentVersion: appInfo.version,
        noReleaseYet: true,
      );
    }
    if (okResponse == null) {
      return UpdateCheckResult(
        currentVersion: appInfo.version,
        errorMessage: lastError?.toString() ?? '网络请求失败',
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(okResponse.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        return UpdateCheckResult(
          currentVersion: appInfo.version,
          errorMessage: '版本响应格式无效',
        );
      }
      final info = parseGitHubReleaseJson(decoded, deviceAbis: appInfo.abis);
      final isNewer = info.version.isNewerThan(appInfo.version);
      if (!isNewer) {
        return UpdateCheckResult(
          currentVersion: appInfo.version,
          latest: info,
          hasUpdate: false,
        );
      }

      if (!force) {
        final ignoredTag = prefs.getString(_keyIgnoredTag);
        if (ignoredTag != null && ignoredTag == info.tagName) {
          return UpdateCheckResult(
            currentVersion: appInfo.version,
            latest: info,
            hasUpdate: false,
          );
        }
      }

      return UpdateCheckResult(
        currentVersion: appInfo.version,
        latest: info,
        hasUpdate: true,
      );
    } catch (e) {
      return UpdateCheckResult(
        currentVersion: appInfo.version,
        errorMessage: '解析版本信息失败: $e',
      );
    }
  }

  Future<String> downloadApk(
    UpdateInfo info, {
    required void Function(int received, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    final asset = info.apkAsset;
    if (asset == null) {
      throw const FormatException('该版本暂未提供 APK 安装包');
    }

    Object? lastError;
    for (final prefix in downloadMirrorPrefixes) {
      if (isCancelled?.call() == true) {
        throw StateError('DOWNLOAD_CANCELLED');
      }
      final url = Uri.parse('$prefix${asset.downloadUrl}');
      try {
        return await downloadApkFileImpl(
          client: _client,
          url: url,
          fileName: asset.name,
          expectedSha256: info.expectedSha256,
          onProgress: onProgress,
          isCancelled: isCancelled,
        );
      } on StateError catch (e) {
        if (e.message == 'DOWNLOAD_CANCELLED') rethrow;
        lastError = e;
      } catch (e) {
        lastError = e;
      }
    }
    throw Exception('下载更新包失败: $lastError');
  }

  static UpdateInfo parseGitHubReleaseJson(
    Map<String, dynamic> json, {
    required List<String> deviceAbis,
  }) {
    final tagName = (json['tag_name'] as String?) ?? '';
    final name = (json['name'] as String?) ?? tagName;
    final body = (json['body'] as String?) ?? '';
    final htmlUrl = (json['html_url'] as String?) ?? releasesPageUrl;
    final publishedAt = json['published_at'] != null
        ? DateTime.tryParse(json['published_at'].toString())
        : null;

    final rawAssets = (json['assets'] as List<dynamic>?) ?? const [];
    final assets = <ReleaseAsset>[];
    for (final item in rawAssets) {
      if (item is! Map<String, dynamic>) continue;
      final assetName = (item['name'] as String?) ?? '';
      final url = (item['browser_download_url'] as String?) ?? '';
      final size = (item['size'] as num?)?.toInt() ?? 0;
      if (assetName.isNotEmpty && url.isNotEmpty) {
        assets.add(
          ReleaseAsset(name: assetName, downloadUrl: url, sizeBytes: size),
        );
      }
    }

    final apkAsset = selectBestApkAsset(assets, deviceAbis);
    final expectedSha256 = apkAsset != null
        ? extractExpectedSha256(body, apkAsset.name)
        : null;

    return UpdateInfo(
      tagName: tagName,
      version: AppVersion.parse(tagName.isNotEmpty ? tagName : name),
      title: name.isNotEmpty ? name : tagName,
      releaseNotes: body.trim(),
      htmlUrl: htmlUrl,
      publishedAt: publishedAt,
      apkAsset: apkAsset,
      expectedSha256: expectedSha256,
    );
  }

  static ReleaseAsset? selectBestApkAsset(
    List<ReleaseAsset> assets,
    List<String> deviceAbis,
  ) {
    final apkAssets = assets.where((a) {
      final lower = a.name.toLowerCase();
      return lower.endsWith('.apk') &&
          !lower.endsWith('.sha1') &&
          !lower.endsWith('.sha256');
    }).toList();
    if (apkAssets.isEmpty) return null;

    for (final abi in deviceAbis) {
      final cleanAbi = abi.trim().toLowerCase();
      if (cleanAbi.isEmpty) continue;
      for (final asset in apkAssets) {
        if (asset.name.toLowerCase().contains(cleanAbi)) {
          return asset;
        }
      }
    }

    for (final asset in apkAssets) {
      final lower = asset.name.toLowerCase();
      if (lower.contains('universal') || lower == 'app-release.apk') {
        return asset;
      }
    }
    return apkAssets.first;
  }

  static String? extractExpectedSha256(String releaseBody, String apkFileName) {
    if (releaseBody.trim().isEmpty) return null;
    final shaRegex = RegExp(r'\b([0-9a-fA-F]{64})\b');
    final lowerName = apkFileName.toLowerCase();

    for (final line in releaseBody.split(RegExp(r'\r?\n'))) {
      if (line.toLowerCase().contains(lowerName)) {
        final match = shaRegex.firstMatch(line);
        if (match != null) {
          return match.group(1)!.toLowerCase();
        }
      }
    }

    final allMatches = shaRegex.allMatches(releaseBody).toList();
    if (allMatches.length == 1 &&
        releaseBody.toLowerCase().contains('sha')) {
      return allMatches.first.group(1)!.toLowerCase();
    }
    return null;
  }
}
