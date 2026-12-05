import '../l10n/l10n.dart';

/// Single book result returned by NJUST Huiwen OPAC search (`openlink.php`).
class LibraryBookItem {
  const LibraryBookItem({
    required this.marcNo,
    required this.title,
    this.author = '',
    this.publisher = '',
    this.callNumber = '',
    this.holdingsSummary = '',
    this.detailUrl = '',
  });

  final String marcNo;
  final String title;
  final String author;
  final String publisher;
  final String callNumber;
  final String holdingsSummary;
  final String detailUrl;
}

/// Borrowed library book record tracked for return/renewal notifications.
class LibraryLoanRecord {
  const LibraryLoanRecord({
    required this.id,
    required this.title,
    required this.dueDate,
    this.barcode = '',
    this.borrowDate,
    this.location = '',
    this.renewCount = 0,
    this.isManual = false,
  });

  final String id;
  final String title;
  final String barcode;
  final DateTime? borrowDate;
  final DateTime dueDate;
  final String location;
  final int renewCount;
  final bool isManual;

  int daysRemainingAt(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return target.difference(today).inDays;
  }

  String statusLabelAt(DateTime now) {
    final days = daysRemainingAt(now);
    if (days < 0) return appL10n.loanOverdue(-days);
    if (days == 0) return appL10n.loanDueToday;
    if (days == 1) return appL10n.loanDueTomorrow;
    return appL10n.loanDaysLeft(days);
  }

  LibraryLoanRecord copyWith({
    String? id,
    String? title,
    String? barcode,
    DateTime? borrowDate,
    DateTime? dueDate,
    String? location,
    int? renewCount,
    bool? isManual,
  }) {
    return LibraryLoanRecord(
      id: id ?? this.id,
      title: title ?? this.title,
      barcode: barcode ?? this.barcode,
      borrowDate: borrowDate ?? this.borrowDate,
      dueDate: dueDate ?? this.dueDate,
      location: location ?? this.location,
      renewCount: renewCount ?? this.renewCount,
      isManual: isManual ?? this.isManual,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'barcode': barcode,
        'borrowDate': borrowDate?.toIso8601String(),
        'dueDate': dueDate.toIso8601String(),
        'location': location,
        'renewCount': renewCount,
        'isManual': isManual,
      };

  factory LibraryLoanRecord.fromJson(Map<String, dynamic> json) {
    return LibraryLoanRecord(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      barcode: (json['barcode'] as String?) ?? '',
      borrowDate: json['borrowDate'] != null
          ? DateTime.tryParse(json['borrowDate'].toString())
          : null,
      dueDate: DateTime.tryParse((json['dueDate'] as String?) ?? '') ??
          DateTime.now(),
      location: (json['location'] as String?) ?? '',
      renewCount: (json['renewCount'] as num?)?.toInt() ?? 0,
      isManual: json['isManual'] as bool? ?? false,
    );
  }
}
