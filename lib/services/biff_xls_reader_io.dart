import 'dart:typed_data';

import 'package:excel2003/excel2003.dart';

/// Reads the first worksheet of a BIFF8 `.xls` workbook into a 2D string grid.
List<List<String>> readBiffFirstSheetRows(Uint8List bytes) {
  final reader = XlsReader.fromBytes(bytes);
  if (reader.sheetCount == 0) return const [];
  final sheet = reader.sheet(0);
  final grid = <List<String>>[];
  for (var r = sheet.firstRow; r < sheet.lastRow; r++) {
    final row = <String>[];
    for (var c = sheet.firstCol; c < sheet.lastCol; c++) {
      final raw = sheet.cell(r, c);
      row.add(raw?.toString() ?? '');
    }
    grid.add(row);
  }
  return grid;
}
