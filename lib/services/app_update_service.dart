import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/update_info.dart';
import 'app_update_platform.dart';
import '../l10n/l10n.dart';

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
  static const String githubRepoUrl = 'https://github.com/$repoOwner/$repoName';
  static const String fallbackVersionName = '1.9.3';
  static const int fallbackVersionCode = 10193;

  static const String cnbRepoPath = 'CJJJYY/JJYYLesson';
  static const String cnbRepoUrl = 'https://cnb.cool/$cnbRepoPath';
  static const String cnbDistPageUrl =
      'https://cnb.cool/$cnbRepoPath/-/tree/dist';
  static const String cnbDistManifestUrl =
      'https://cnb.cool/$cnbRepoPath/-/git/raw/dist/update.json';

  static const String releasesPageUrl =
      'https://github.com/$repoOwner/$repoName/releases';
  static const String distManifestRawUrl =
      'https://raw.githubusercontent.com/$repoOwner/$repoName/dist/update.json';
  static const String distManifestJsDelivrUrl =
      'https://fastly.jsdelivr.net/gh/$repoOwner/$repoName@dist/update.json';
  static const String githubApiLatestUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';

  static const List<String> manifestCandidateUrls = [
    cnbDistManifestUrl,
    distManifestRawUrl,
    githubApiLatestUrl,
  ];

  static const List<String> downloadMirrorPrefixes = [
    'https://gh-proxy.org/',
    'https://gh-proxy.com/',
    '',
  ];

  /// Whether [uri] points to a first-party HTTPS release host (CNB or GitHub).
  static bool isTrustedFirstPartyAssetUri(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https') return false;
    final host = uri.host.toLowerCase();
    return host == 'cnb.cool' ||
        host == 'github.com' ||
        host == 'raw.githubusercontent.com' ||
        host.endsWith('.githubusercontent.com');
  }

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

    final candidateUrls = manifestCandidateUrls.map(Uri.parse).toList();

    UpdateInfo? parsedInfo;
    var notFoundCount = 0;
    Object? lastError;

    for (final url in candidateUrls) {
      try {
        final headers = url.host == 'api.github.com'
            ? const {
                'Accept': 'application/vnd.github+json',
                'User-Agent': 'JJYYSchedule-Updater/1.3',
              }
            : const {
                'Accept': 'application/json',
                'Cache-Control': 'no-cache',
                'User-Agent': 'JJYYSchedule-Updater/1.3',
              };
        final resp = await _client
            .get(url, headers: headers)
            .timeout(const Duration(seconds: 8));

        if (resp.statusCode == 404) {
          notFoundCount++;
          continue;
        }
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
          if (decoded is! Map<String, dynamic>) {
            lastError = appL10n.svcUpd0;
            continue;
          }
          final candidate =
              parseGitHubReleaseJson(decoded, deviceAbis: appInfo.abis);
          final hasValidVersion = candidate.tagName.trim().isNotEmpty ||
              candidate.version.major > 0 ||
              candidate.version.minor > 0 ||
              candidate.version.patch > 0;
          if (!hasValidVersion) {
            lastError = appL10n.svcUpd1;
            continue;
          }
          parsedInfo = candidate;
          break;
        }
        lastError = appL10n.svcUpd2(resp.statusCode);
      } catch (e) {
        lastError = e;
      }
    }

    if (parsedInfo == null) {
      if (notFoundCount == candidateUrls.length) {
        return UpdateCheckResult(
          currentVersion: appInfo.version,
          noReleaseYet: true,
        );
      }
      return UpdateCheckResult(
        currentVersion: appInfo.version,
        errorMessage: lastError?.toString() ?? appL10n.svcUpd3,
      );
    }

    final isNewer = parsedInfo.version.isNewerThan(appInfo.version);
    if (!isNewer) {
      return UpdateCheckResult(
        currentVersion: appInfo.version,
        latest: parsedInfo,
        hasUpdate: false,
      );
    }

    if (!force) {
      final ignoredTag = prefs.getString(_keyIgnoredTag);
      if (ignoredTag != null && ignoredTag == parsedInfo.tagName) {
        return UpdateCheckResult(
          currentVersion: appInfo.version,
          latest: parsedInfo,
          hasUpdate: false,
        );
      }
    }

    return UpdateCheckResult(
      currentVersion: appInfo.version,
      latest: parsedInfo,
      hasUpdate: true,
    );
  }

  static bool _isGitHubDownloadHost(String host) {
    final lower = host.toLowerCase();
    return lower == 'github.com' ||
        lower == 'raw.githubusercontent.com' ||
        lower.endsWith('.githubusercontent.com');
  }

  /// Whether [uri] goes through one of the [downloadMirrorPrefixes] proxies.
  static bool isThirdPartyMirror(Uri uri) {
    final s = uri.toString();
    return downloadMirrorPrefixes
        .where((p) => p.isNotEmpty)
        .any(s.startsWith);
  }

  static List<Uri> buildDownloadCandidateUrls(ReleaseAsset asset) {
    final rawCandidates = <String>[
      asset.downloadUrl,
      ...asset.mirrorUrls,
    ];
    final result = <Uri>[];
    final seen = <String>{};

    void addUnique(String raw) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return;
      final parsed = Uri.tryParse(trimmed);
      if (parsed == null || !parsed.hasScheme) return;
      final key = parsed.toString();
      if (seen.add(key)) {
        result.add(parsed);
      }
    }

    for (final raw in rawCandidates) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final parsed = Uri.tryParse(trimmed);
      if (parsed == null || !parsed.hasScheme) continue;
      if (_isGitHubDownloadHost(parsed.host)) {
        for (final prefix in downloadMirrorPrefixes) {
          addUnique('$prefix$trimmed');
        }
      } else {
        addUnique(trimmed);
      }
    }
    return result;
  }

  Future<String> downloadApk(
    UpdateInfo info, {
    required void Function(int received, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    final asset = info.apkAsset;
    if (asset == null) {
      throw FormatException(appL10n.svcUpd4);
    }

    // Third-party mirrors can serve a different file; without a published
    // 64-hex SHA-256 to verify against, only fetch from first-party hosts.
    final hasChecksum =
        RegExp(r'^[0-9a-fA-F]{64}$').hasMatch((info.expectedSha256 ?? '').trim());
    final candidateUris = buildDownloadCandidateUrls(asset)
        .where((u) => hasChecksum || !isThirdPartyMirror(u))
        .toList();
    if (candidateUris.isEmpty) {
      throw FormatException(appL10n.svcUpd5);
    }

    Object? lastError;
    for (final url in candidateUris) {
      if (isCancelled?.call() == true) {
        throw StateError('DOWNLOAD_CANCELLED');
      }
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
    throw Exception(appL10n.svcUpd6(lastError ?? ""));
  }

  static UpdateInfo parseGitHubReleaseJson(
    Map<String, dynamic> json, {
    required List<String> deviceAbis,
  }) {
    final tagName = (json['tag_name'] as String?) ?? '';
    final name = (json['name'] as String?) ?? tagName;
    final body = (json['body'] as String?) ?? '';
    final rawHtmlUrl = ((json['html_url'] as String?) ?? '').trim();
    final parsedHtmlUri = Uri.tryParse(rawHtmlUrl);
    final htmlHost = parsedHtmlUri?.host.toLowerCase() ?? '';
    final htmlUrl = (parsedHtmlUri != null &&
            parsedHtmlUri.scheme.toLowerCase() == 'https' &&
            (htmlHost == 'cnb.cool' || htmlHost == 'github.com'))
        ? parsedHtmlUri.toString()
        : cnbDistPageUrl;
    final publishedAt = json['published_at'] != null
        ? DateTime.tryParse(json['published_at'].toString())
        : null;

    final rawAssets = (json['assets'] as List<dynamic>?) ?? const [];
    final assets = <ReleaseAsset>[];
    final sha256Pattern = RegExp(r'^[0-9a-f]{64}$');
    for (final item in rawAssets) {
      if (item is! Map<String, dynamic>) continue;
      final assetName = (item['name'] as String?) ?? '';
      final url = ((item['browser_download_url'] as String?) ?? '').trim();
      final parsedUrl = Uri.tryParse(url);
      if (assetName.isEmpty ||
          parsedUrl == null ||
          !isTrustedFirstPartyAssetUri(parsedUrl)) {
        continue;
      }
      final size = (item['size'] as num?)?.toInt() ?? 0;
      final rawSha = (item['sha256'] as String?)?.trim().toLowerCase();
      final validSha =
          rawSha != null && sha256Pattern.hasMatch(rawSha) ? rawSha : null;
      final rawMirrors = (item['mirror_urls'] as List<dynamic>?) ?? const [];
      final mirrorUrls = rawMirrors
          .map((e) => e.toString().trim())
          .where((e) {
            final u = Uri.tryParse(e);
            return u != null && isTrustedFirstPartyAssetUri(u);
          })
          .toList(growable: false);
      assets.add(
        ReleaseAsset(
          name: assetName,
          downloadUrl: parsedUrl.toString(),
          sizeBytes: size,
          sha256: validSha,
          mirrorUrls: mirrorUrls,
        ),
      );
    }

    final apkAsset = selectBestApkAsset(assets, deviceAbis);
    final expectedSha256 = apkAsset?.sha256 ??
        (apkAsset != null ? extractExpectedSha256(body, apkAsset.name) : null);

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
