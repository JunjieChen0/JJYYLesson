enum LostFoundPostType {
  found('zl', '招领'),
  lost('sw', '失物');

  const LostFoundPostType(this.apiValue, this.label);

  final String apiValue;
  final String label;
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
  final List<String> attachmentUrls;

  bool get hasValidPhoto =>
      photoToken.trim().isNotEmpty &&
      photoToken.trim().toLowerCase() != 'null';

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
