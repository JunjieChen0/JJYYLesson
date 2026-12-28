/// One entry of the lists that lead to a room: a building, a floor or a room.
class DormOption {
  const DormOption({required this.name, required this.value});

  final String name;

  /// What the school wants to be sent back.
  final String value;
}

/// The kinds of dormitories in Jiangyin. The school's system there knows a
/// room by one number, put together differently for each of them.
enum JiangyinDormKind {
  /// Two digits of the building and three of the room: 10103.
  student,

  /// The same after the name, the room with three or four digits: 教师公寓01103.
  teacher,

  /// The name of the building and four characters of the room: 诚意楼A102.
  youth;

  static const String _teacherPrefix = '教师公寓';
  static final RegExp _buildingNumber = RegExp(r'^\d{1,2}$');

  /// The number to ask with, or null when a part cannot be right.
  String? accountOf({required String building, required String room}) {
    final place = building.trim();
    final door = room.trim().toUpperCase();
    final isRight = switch (this) {
      student =>
        _buildingNumber.hasMatch(place) && RegExp(r'^\d{3}$').hasMatch(door),
      teacher =>
        _buildingNumber.hasMatch(place) && RegExp(r'^\d{3,4}$').hasMatch(door),
      youth => place.isNotEmpty && RegExp(r'^[A-Z\d]{4}$').hasMatch(door),
    };
    if (!isRight) return null;
    return switch (this) {
      student => '${place.padLeft(2, '0')}$door',
      teacher => '$_teacherPrefix${place.padLeft(2, '0')}$door',
      youth => '$place$door',
    };
  }
}

/// The room whose electricity is watched.
class DormRoom {
  /// [path] is the school's area, building, floor and room.
  const DormRoom.nanjing({required this.label, required this.path})
      : isJiangyin = false;

  DormRoom.jiangyin(String account)
      : isJiangyin = true,
        label = account,
        path = [account];

  const DormRoom._({
    required this.isJiangyin,
    required this.label,
    required this.path,
  });

  final bool isJiangyin;
  final String label;
  final List<String> path;

  bool isSameAs(DormRoom other) =>
      isJiangyin == other.isJiangyin && path.join('\n') == other.path.join('\n');

  Map<String, dynamic> toJson() =>
      {'jiangyin': isJiangyin, 'label': label, 'path': path};

  static DormRoom? fromJson(Object? json) => switch (json) {
        {
          'jiangyin': final bool isJiangyin,
          'label': final String label,
          'path': final List<dynamic> path,
        }
            when path.length == (isJiangyin ? 1 : 4) =>
          DormRoom._(
            isJiangyin: isJiangyin,
            label: label,
            path: [for (final part in path) '$part'],
          ),
        _ => null,
      };
}

class DormPowerReading {
  const DormPowerReading({
    required this.left,
    required this.checkedAt,
    this.meterTime = '',
  });

  /// Kilowatt-hours in Nanjing, yuan in Jiangyin.
  final double left;
  final DateTime checkedAt;

  /// When the school read the meter, as it says so.
  final String meterTime;

  Map<String, dynamic> toJson() => {
        'left': left,
        'checkedAt': checkedAt.toIso8601String(),
        'meterTime': meterTime,
      };

  static DormPowerReading? fromJson(Object? json) {
    if (json is! Map) return null;
    final left = json['left'];
    final checkedAt = DateTime.tryParse('${json['checkedAt']}');
    if (left is! num || checkedAt == null) return null;
    return DormPowerReading(
      left: left.toDouble(),
      checkedAt: checkedAt,
      meterTime: '${json['meterTime'] ?? ''}',
    );
  }
}

class DormPower {
  const DormPower({
    required this.room,
    this.reading,
    this.threshold = defaultThreshold,
    this.alertEnabled = true,
  });

  static const double defaultThreshold = 20;

  final DormRoom room;
  final DormPowerReading? reading;
  final double threshold;
  final bool alertEnabled;

  bool get isLow => switch (reading) {
        final reading? => reading.left < threshold,
        null => false,
      };

  /// What a warning is about: once for a room and a limit.
  String get warning => '${room.path.join('/')} < $threshold';

  DormPower withReading(DormPowerReading reading) => _copy(reading: reading);

  DormPower withAlert({bool? isEnabled, double? threshold}) => _copy(
        alertEnabled: isEnabled,
        threshold: threshold,
      );

  DormPower _copy({
    DormPowerReading? reading,
    double? threshold,
    bool? alertEnabled,
  }) =>
      DormPower(
        room: room,
        reading: reading ?? this.reading,
        threshold: threshold ?? this.threshold,
        alertEnabled: alertEnabled ?? this.alertEnabled,
      );

  Map<String, dynamic> toJson() => {
        'room': room.toJson(),
        'reading': reading?.toJson(),
        'threshold': threshold,
        'alertEnabled': alertEnabled,
      };

  static DormPower? fromJson(Map<String, dynamic> json) {
    final room = DormRoom.fromJson(json['room']);
    if (room == null) return null;
    return DormPower(
      room: room,
      reading: DormPowerReading.fromJson(json['reading']),
      threshold: (json['threshold'] as num?)?.toDouble() ?? defaultThreshold,
      alertEnabled: json['alertEnabled'] as bool? ?? true,
    );
  }
}
