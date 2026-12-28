/// A teacher as the school's site of personal pages lists them.
class Tutor {
  const Tutor({
    required this.name,
    required this.page,
    this.collegeId = '',
    this.department = '',
    this.career = '',
    this.subject = '',
    this.guidance = '',
    this.photo,
  });

  /// Null without a name.
  static Tutor? fromJson(Map<dynamic, dynamic> json) {
    String text(String key) => '${json[key] ?? ''}'.trim();
    final name = text('title');
    if (name.isEmpty) return null;
    final photo = text('headerPic');
    return Tutor(
      name: name,
      page: _onSite(text('cnUrl')),
      collegeId: text('siteId'),
      department: text('department'),
      career: text('career'),
      subject: text('exField5'),
      guidance: '${text('exField6')} ${text('exField7')}'.trim(),
      photo: photo.isEmpty || photo.endsWith('/none.jpg')
          ? null
          : _onSite(photo),
    );
  }

  static final Uri site = Uri.https('teacher.njust.edu.cn', '/');

  final String name;

  /// The personal page; a few have none.
  final Uri? page;
  final String collegeId;
  final String department;
  final String career;
  final String subject;

  /// Whom they supervise, in words that everybody chose for themselves.
  final String guidance;
  final Uri? photo;

  bool get guidesDoctors => guidance.contains('博');
  bool get guidesMasters => guidance.contains('硕');

  /// [address] encrypted, if it is on [site].
  static Uri? _onSite(String address) {
    if (address.isEmpty) return null;
    final uri = Uri.tryParse(address);
    if (uri == null) return null;
    final full = site.resolveUri(uri);
    return full.host == site.host ? full.replace(scheme: 'https') : null;
  }
}

/// What a personal page says, apart from what [Tutor] has.
class TutorProfile {
  const TutorProfile({this.fields = const [], this.sections = const []});

  final List<({String label, String value})> fields;
  final List<({String title, String html})> sections;

  bool get isEmpty => fields.isEmpty && sections.isEmpty;
}

/// Which teachers to list.
typedef TutorFilter = ({
  TutorKind kind,
  String collegeId,
  String career,
  String search,
});

enum TutorKind { tutors, doctoral, everyone }

/// How many supervisors there are of each kind.
class TutorStats {
  const TutorStats({
    required this.total,
    required this.doctoral,
    required this.colleges,
    required this.careers,
  });

  factory TutorStats.of(List<Tutor> tutors, Map<String, String> collegeNames) {
    final colleges = <String, ({int total, int doctoral})>{};
    final careers = <String, int>{};
    for (final tutor in tutors) {
      final known = colleges[tutor.collegeId] ?? (total: 0, doctoral: 0);
      colleges[tutor.collegeId] = (
        total: known.total + 1,
        doctoral: known.doctoral + (tutor.guidesDoctors ? 1 : 0),
      );
      // “研究员（自然科学）” counts as “研究员”.
      final career = tutor.career.split(RegExp('[（(]')).first.trim();
      careers[career] = (careers[career] ?? 0) + 1;
    }
    return TutorStats(
      total: tutors.length,
      doctoral: tutors.where((tutor) => tutor.guidesDoctors).length,
      colleges: [
        for (final MapEntry(:key, :value) in colleges.entries)
          (
            id: key,
            name: collegeNames[key] ?? '',
            total: value.total,
            doctoral: value.doctoral,
          ),
      ]..sort((a, b) => b.total.compareTo(a.total)),
      careers: [
        for (final MapEntry(:key, :value) in careers.entries)
          (name: key, total: value),
      ]..sort((a, b) => b.total.compareTo(a.total)),
    );
  }

  final int total;
  final int doctoral;
  final List<({String id, String name, int total, int doctoral})> colleges;
  final List<({String name, int total})> careers;
}
