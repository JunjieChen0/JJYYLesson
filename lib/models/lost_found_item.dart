import '../l10n/l10n.dart';

enum LostFoundPostType {
  found('zl'),
  lost('sw');

  const LostFoundPostType(this.apiValue);

  final String apiValue;

  String get label => switch (this) {
        LostFoundPostType.found => appL10n.lostFoundTypeFound,
        LostFoundPostType.lost => appL10n.lostFoundTypeLost,
      };
}

class LostFoundCategory {
  const LostFoundCategory({required this.id, required this.name});

  final String id;
  final String name;

  static const List<LostFoundCategory> defaultCategories = [
    LostFoundCategory(id: 'all', name: '全部类型'),
    LostFoundCategory(id: 'WP_YKT', name: '一卡通'),
    LostFoundCategory(id: 'WP_XSZ', name: '学生证'),
    LostFoundCategory(id: 'WP_SFZ', name: '身份证/市民卡'),
    LostFoundCategory(id: 'WP_DZSM', name: '电子数码'),
    LostFoundCategory(id: 'WP_QB', name: '钱包/背包'),
    LostFoundCategory(id: 'WP_QT', name: '其他'),
  ];

  static String labelForId(String id) {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return '';
    for (final cat in defaultCategories) {
      if (cat.id == trimmed) return cat.name;
    }
    return '';
  }
}

class LostFoundItem {
  const LostFoundItem({
    required this.wid,
    required this.postType,
    required this.title,
    required this.description,
    required this.publishTime,
    this.photoToken = '',
    this.categoryId = '',
    this.categoryLabel = '',
    this.pickupLocation = '',
    this.contactName = '',
    this.contactInfo = '',
    this.contactType = '',
    this.cardName = '',
    this.cardNumber = '',
    this.place = '',
    this.statusLabel = '',
    this.attachmentUrls = const [],
  });

  final String wid;
  final LostFoundPostType postType;
  final String title;
  final String description;
  final String publishTime;
  final String photoToken;
  final String categoryId;
  final String categoryLabel;
  final String pickupLocation;
  final String contactName;
  final String contactInfo;
  final String contactType;
  final String cardName;
  final String cardNumber;
  final String place;
  final String statusLabel;
  final List<String> attachmentUrls;

  bool get hasValidPhoto =>
      photoToken.trim().isNotEmpty &&
      photoToken.trim().toLowerCase() != 'null';

  static String contactTypeLabelForCode(String code) {
    switch (code.trim().toUpperCase()) {
      case 'LXFS_SJ':
        return appL10n.contactPhone;
      case 'LXFS_WX':
        return appL10n.contactWechat;
      case 'LXFS_QQ':
        return 'QQ';
      case 'LXFS_YX':
        return appL10n.contactEmail;
      default:
        return '';
    }
  }

  LostFoundItem copyWith({
    String? title,
    String? description,
    String? publishTime,
    String? photoToken,
    String? categoryId,
    String? categoryLabel,
    String? pickupLocation,
    String? contactName,
    String? contactInfo,
    String? contactType,
    String? cardName,
    String? cardNumber,
    String? place,
    String? statusLabel,
    List<String>? attachmentUrls,
  }) =>
      LostFoundItem(
        wid: wid,
        postType: postType,
        title: title ?? this.title,
        description: description ?? this.description,
        publishTime: publishTime ?? this.publishTime,
        photoToken: photoToken ?? this.photoToken,
        categoryId: categoryId ?? this.categoryId,
        categoryLabel: categoryLabel ?? this.categoryLabel,
        pickupLocation: pickupLocation ?? this.pickupLocation,
        contactName: contactName ?? this.contactName,
        contactInfo: contactInfo ?? this.contactInfo,
        contactType: contactType ?? this.contactType,
        cardName: cardName ?? this.cardName,
        cardNumber: cardNumber ?? this.cardNumber,
        place: place ?? this.place,
        statusLabel: statusLabel ?? this.statusLabel,
        attachmentUrls: attachmentUrls ?? this.attachmentUrls,
      );
}

class LostFoundPageResult {
  const LostFoundPageResult({
    required this.items,
    required this.total,
    required this.pageNumber,
    required this.pageSize,
  });

  final List<LostFoundItem> items;
  final int total;
  final int pageNumber;
  final int pageSize;

  bool get hasMore => pageNumber * pageSize < total;
}

/// What the user is about to post.
class LostFoundDraft {
  const LostFoundDraft({
    required this.postType,
    required this.title,
    required this.categoryId,
    required this.description,
    required this.contactName,
    required this.contactType,
    required this.contact,
    this.place = '',
    this.cardName = '',
    this.cardNumber = '',
  });

  static const List<String> contactTypes = [
    'LXFS_SJ',
    'LXFS_WX',
    'LXFS_QQ',
    'LXFS_YX',
  ];
  static const Set<String> _cards = {'WP_YKT', 'WP_XSZ', 'WP_SFZ'};

  /// Whether [categoryId] is a card with a name and number on it.
  static bool isCard(String categoryId) => _cards.contains(categoryId);

  final LostFoundPostType postType;
  final String title;
  final String categoryId;
  final String description;
  final String contactName;
  final String contactType;
  final String contact;
  final String place;
  final String cardName;
  final String cardNumber;

  /// Under the names of the school's form.
  Map<String, String> toFields() => {
        'BT': title,
        'WPLX': categoryId,
        'LXRXM': contactName,
        'LXFSLX': contactType,
        'LXFS': contact,
        'WPMS': description,
        if (postType == LostFoundPostType.found) 'LQDD': place,
        if (isCard(categoryId)) ...{'KPXM': cardName, 'KPHM': cardNumber},
      };
}
