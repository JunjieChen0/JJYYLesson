/// Semantic version representation supporting GitHub tags like `v1.3.0` and `1.3.0+10130`.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.build = 0,
  });

  final int major;
  final int minor;
  final int patch;
  final int build;

  static AppVersion parse(String raw, {int? buildOverride}) {
    final trimmed = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final plusParts = trimmed.split('+');
    final versionCore = plusParts.first.split('-').first;
    final segments = versionCore.split('.');

    int segAt(int index) {
      if (index >= segments.length) return 0;
      final digits = RegExp(r'\d+').firstMatch(segments[index])?.group(0);
      return digits != null ? int.parse(digits) : 0;
    }

    var parsedBuild = 0;
    if (plusParts.length > 1) {
      final buildDigits = RegExp(r'\d+').firstMatch(plusParts[1])?.group(0);
      if (buildDigits != null) {
        parsedBuild = int.parse(buildDigits);
      }
    }

    return AppVersion(
      major: segAt(0),
      minor: segAt(1),
      patch: segAt(2),
      build: buildOverride ?? parsedBuild,
    );
  }

  String get displayName => '$major.$minor.$patch';

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    if (build > 0 && other.build > 0) {
      return build.compareTo(other.build);
    }
    return 0;
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      major == other.major &&
      minor == other.minor &&
      patch == other.patch &&
      build == other.build;

  @override
  int get hashCode => Object.hash(major, minor, patch, build);

  @override
  String toString() => build > 0 ? '$displayName+$build' : displayName;
}

class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
    this.sha256,
    this.mirrorUrls = const [],
  });

  final String name;
  final String downloadUrl;
  final int sizeBytes;
  final String? sha256;
  final List<String> mirrorUrls;
}

class UpdateInfo {
  const UpdateInfo({
    required this.tagName,
    required this.version,
    required this.title,
    required this.releaseNotes,
    required this.htmlUrl,
    required this.publishedAt,
    required this.apkAsset,
    this.expectedSha256,
  });

  final String tagName;
  final AppVersion version;
  final String title;
  final String releaseNotes;
  final String htmlUrl;
  final DateTime? publishedAt;
  final ReleaseAsset? apkAsset;
  final String? expectedSha256;
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    this.latest,
    this.hasUpdate = false,
    this.noReleaseYet = false,
    this.errorMessage,
  });

  final AppVersion currentVersion;
  final UpdateInfo? latest;
  final bool hasUpdate;
  final bool noReleaseYet;
  final String? errorMessage;
}
