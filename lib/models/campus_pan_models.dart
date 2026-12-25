/// One file or folder in the campus cloud drive.
class PanEntry {
  const PanEntry({
    required this.id,
    required this.name,
    required this.isFolder,
    required this.size,
    required this.modifiedAt,
    required this.canDownload,
  });

  factory PanEntry.fromJson(Map<String, dynamic> json) {
    final seconds = _asInt(json['LastModifyTime']);
    return PanEntry(
      id: _asInt(json['Id']),
      name: '${json['FileName'] ?? ''}',
      // 0 is a file; every other type is some kind of folder.
      isFolder: _asInt(json['FileType']) != 0,
      size: _asInt(json['FileSize']),
      modifiedAt: seconds > 0
          ? DateTime.fromMillisecondsSinceEpoch(seconds * 1000)
          : null,
      canDownload: json['CanDownload'] != false,
    );
  }

  final int id;
  final String name;
  final bool isFolder;
  final int size;
  final DateTime? modifiedAt;
  final bool canDownload;
}

class PanFolderPage {
  const PanFolderPage({required this.entries, required this.total});

  factory PanFolderPage.fromJson(Map<String, dynamic> json) => PanFolderPage(
        entries: [
          for (final item in json['List'] as List? ?? const [])
            if (item is Map<String, dynamic>) PanEntry.fromJson(item),
        ],
        total: _asInt(json['TotalCount']),
      );

  final List<PanEntry> entries;
  final int total;
}

int _asInt(Object? value) => switch (value) {
      final num n => n.toInt(),
      final String s => int.tryParse(s) ?? 0,
      _ => 0,
    };
