class CampusOption {
  const CampusOption({required this.id, required this.name});

  final String id;
  final String name;
}

class BuildingOption {
  const BuildingOption({required this.id, required this.name});

  final String id;
  final String name;
}

/// The building a classroom is in, judged by its name, or null.
BuildingOption? buildingOfRoom(String room, List<BuildingOption> buildings) {
  // The school writes the numerals both as one character and as letters.
  String plain(String text) => text
      .replaceAll(RegExp(r'\s'), '')
      .toUpperCase()
      .replaceAll('Ⅳ', 'IV')
      .replaceAll('Ⅲ', 'III')
      .replaceAll('Ⅱ', 'II')
      .replaceAll('Ⅰ', 'I');
  // Rooms go without the 楼 of their building: 江阴格物B201 in 格物楼B.
  final name = plain(room).replaceAll('楼', '');
  // First with its wing, such as 楼A, then without. The longest name wins, as
  // one may be part of another.
  for (final ending in [r'^江阴|教学楼$', r'^江阴|教学楼$|楼[A-Z]?$']) {
    BuildingOption? found;
    var length = 0;
    for (final building in buildings) {
      final key = plain(building.name)
          .replaceAll(RegExp(ending), '')
          .replaceAll('楼', '');
      if (key.length <= length) continue;
      final isNumeral = RegExp(r'^[IV]+$').hasMatch(key);
      if (isNumeral ? name.startsWith('$key-') : name.contains(key)) {
        found = building;
        length = key.length;
      }
    }
    if (found != null) return found;
  }
  return null;
}

/// One room by weekday (1..7). Empty if the school lists no such room.
typedef ClassroomWeek = Map<int, ClassroomStatus>;

class ClassroomQueryMeta {
  const ClassroomQueryMeta({
    required this.semesters,
    required this.selectedSemester,
    required this.campuses,
  });

  final List<String> semesters;
  final String selectedSemester;
  final List<CampusOption> campuses;

  static const List<CampusOption> defaultCampuses = [
    CampusOption(id: '01', name: '孝陵卫'),
    CampusOption(id: '4y', name: '江阴校区'),
  ];
}

class ClassroomSlotStatus {
  const ClassroomSlotStatus({
    required this.slotIndex,
    required this.label,
    required this.startSection,
    required this.endSection,
    required this.isFree,
    this.occupiedText = '',
    this.isUnknown = false,
  });

  final int slotIndex;
  final String label;
  final int startSection;
  final int endSection;
  final bool isFree;
  final String occupiedText;

  /// The school's answer does not cover this period, so it is not known to be
  /// free ([isFree] is false).
  final bool isUnknown;
}

class ClassroomStatus {
  const ClassroomStatus({
    required this.name,
    required this.slots,
    this.capacity,
    this.buildingName = '',
    this.fromFreeQuery = false,
  });

  final String name;
  final int? capacity;
  final String buildingName;
  final bool fromFreeQuery;
  final List<ClassroomSlotStatus> slots;

  static const List<({String label, int start, int end})> bigSectionDefs = [
    (label: '1-3节', start: 1, end: 3),
    (label: '4-5节', start: 4, end: 5),
    (label: '6-7节', start: 6, end: 7),
    (label: '8-10节', start: 8, end: 10),
    (label: '11-13节', start: 11, end: 13),
  ];

  Iterable<ClassroomSlotStatus> _slotsIn(int startSection, int endSection) =>
      slots.where(
        (s) => s.startSection <= endSection && s.endSection >= startSection,
      );

  bool isFreeForRange(int startSection, int endSection) {
    final matching = _slotsIn(startSection, endSection);
    if (matching.isEmpty) return false;
    return matching.every((s) => s.isFree);
  }

  /// Whether nothing in the range is known to be free, but something may be.
  bool isUnknownForRange(int startSection, int endSection) {
    final matching = _slotsIn(startSection, endSection);
    return matching.any((s) => s.isUnknown) && !matching.any((s) => s.isFree);
  }
}
