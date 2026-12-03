import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/library_models.dart';
import 'njust_session.dart';

/// NJUST Huiwen OPAC catalog search & reader loan tracker (`202.119.83.14:8080`).
class LibraryOpacService {
  LibraryOpacService(this.session);

  final NjustSession session;

  static const String _prefsLoansKey = 'jjyy_library_loans_v1';

  static final Uri opacBaseUri = Uri.parse('http://202.119.83.14:8080/opac/');
  static final Uri opacSearchUri =
      Uri.parse('http://202.119.83.14:8080/opac/openlink.php');
  static final Uri readerLoansUri =
      Uri.parse('http://202.119.83.14:8080/reader/book_lst.php');
  static final Uri readerHomeUri =
      Uri.parse('http://202.119.83.14:8080/reader/redr_info.php');

  Future<List<LibraryBookItem>> searchBooks(
    String keyword, {
    int page = 1,
  }) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return const [];
    final uri = opacSearchUri.replace(
      queryParameters: {
        'strSearchType': 'title',
        'match_flag': 'forward',
        'historyCount': '1',
        'strText': trimmed,
        'doctype': 'ALL',
        'with_ebook': 'on',
        'displaypg': '20',
        'showmode': 'list',
        'sort': 'CATA_DATE',
        'orderby': 'desc',
        'dept': 'ALL',
        'page': '$page',
      },
    );
    final html = await session.getHtml(uri);
    return parseOpacSearchHtml(html);
  }

  /// Parses Huiwen OPAC `<ol id="search_book_list">` HTML search results.
  static List<LibraryBookItem> parseOpacSearchHtml(String html) {
    final doc = html_parser.parse(html);
    final items = doc.querySelectorAll('#search_book_list li.book_list_info');
    final results = <LibraryBookItem>[];

    for (final li in items) {
      final link = li.querySelector('h3 a');
      final href = (link?.attributes['href'] ?? '').trim();
      final marcMatch = RegExp(r'marc_no=([^&]+)').firstMatch(href);
      final marcNo = marcMatch?.group(1) ?? '';

      var title = (link?.text ?? '')
          .replaceAll(RegExp(r'^\d+\.\s*'), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (title.isEmpty) continue;

      final h3Text = (li.querySelector('h3')?.text ?? '').trim();
      final callMatch =
          RegExp(r'([A-Z]{1,2}\d+(?:\.\d+)?(?:/[\w\-.]+)?)').firstMatch(h3Text);
      final callNo = callMatch?.group(1) ?? '';

      final pElem = li.querySelector('p');
      var author = '';
      var holdingsSummary = '';
      if (pElem != null) {
        final spanText = (pElem.querySelector('span')?.text ?? '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        holdingsSummary = spanText;
        final fullP = pElem.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (spanText.isNotEmpty && fullP.contains(spanText)) {
          author = fullP.replaceFirst(spanText, '').trim();
        } else {
          author = fullP;
        }
      }

      results.add(
        LibraryBookItem(
          marcNo: marcNo,
          title: title,
          author: author,
          callNumber: callNo,
          holdingsSummary: holdingsSummary,
          detailUrl: href.isNotEmpty
              ? 'http://202.119.83.14:8080/opac/${href.replaceFirst(RegExp(r'^/'), '')}'
              : '',
        ),
      );
    }

    return results;
  }

  /// Attempts to fetch authenticated borrower records from Huiwen `reader/book_lst.php`.
  Future<List<LibraryLoanRecord>> fetchReaderLoans() async {
    final html = await session.getHtml(readerLoansUri);
    if (html.contains('reader/login') ||
        html.contains('redr_verify') ||
        html.contains('请输入密码') ||
        html.contains('统一身份认证')) {
      throw const FormatException(
        '需先在校园网或 WebVPN 登录我的图书馆（若无法直连可使用下方“手动登记借阅”追踪到期提醒）',
      );
    }
    return parseReaderLoanListHtml(html);
  }

  /// Parses Huiwen `reader/book_lst.php` `<table class="table_line">` current loan rows.
  static List<LibraryLoanRecord> parseReaderLoanListHtml(String html) {
    final doc = html_parser.parse(html);
    final rows = doc.querySelectorAll('table.table_line tr');
    final loans = <LibraryLoanRecord>[];

    for (final tr in rows) {
      final cells = tr
          .querySelectorAll('td')
          .map((e) => e.text.replaceAll(RegExp(r'\s+'), ' ').trim())
          .toList();
      if (cells.length < 4) continue;

      final barcode = cells[0];
      final title = cells[1];
      final dateMatches = RegExp(r'(\d{4}-\d{2}-\d{2})')
          .allMatches(cells.join(' '))
          .map((m) => m.group(1)!)
          .toList();
      if (title.isEmpty || dateMatches.isEmpty) continue;

      final borrowDate =
          dateMatches.length >= 2 ? DateTime.tryParse(dateMatches.first) : null;
      final dueDate = DateTime.tryParse(dateMatches.last);
      if (dueDate == null) continue;

      final renewCount = cells.length >= 5
          ? (int.tryParse(cells[4].replaceAll(RegExp(r'\D'), '')) ?? 0)
          : 0;
      final location = cells.length >= 6 ? cells[5] : '';

      loans.add(
        LibraryLoanRecord(
          id: 'opac_${barcode.isNotEmpty ? barcode : title.hashCode}',
          title: title,
          barcode: barcode,
          borrowDate: borrowDate,
          dueDate: dueDate,
          location: location,
          renewCount: renewCount,
          isManual: false,
        ),
      );
    }
    return loans;
  }

  static Future<List<LibraryLoanRecord>> loadSavedLoans() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsLoansKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final list = decoded
          .whereType<Map>()
          .map((e) => LibraryLoanRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return list;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveLoans(List<LibraryLoanRecord> loans) async {
    final prefs = await SharedPreferences.getInstance();
    final sorted = List<LibraryLoanRecord>.from(loans)
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    await prefs.setString(
      _prefsLoansKey,
      jsonEncode(sorted.map((e) => e.toJson()).toList()),
    );
  }
}
