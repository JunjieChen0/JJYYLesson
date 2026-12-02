import 'dart:typed_data';

import 'package:excel2003/excel2003.dart';

/// Reads the first worksheet of a BIFF8 `.xls` workbook into a 2D string grid.
List<List<String>> readBiffFirstSheetRows(Uint8List bytes) {
  final reader = XlsReader.fromBytes(bytes);
  if (reader.sheetCount == 0) return const [];
  final sheet = reader.sheet(0);

  var startRow = sheet.firstRow;
  var endRow = sheet.lastRow;
  var startCol = sheet.firstCol;
  var endCol = sheet.lastCol;
  var sawCell = false;

  for (final cell in sheet.cells) {
    if (!sawCell) {
      sawCell = true;
      if (endRow <= startRow) startRow = cell.row;
      if (endCol <= startCol) startCol = cell.col;
    }
    if (cell.row < startRow) startRow = cell.row;
    if (cell.row + 1 > endRow) endRow = cell.row + 1;
    if (cell.col < startCol) startCol = cell.col;
    if (cell.col + 1 > endCol) endCol = cell.col + 1;
  }

  if (endRow <= startRow || endCol <= startCol) {
    return const [];
  }

  final grid = <List<String>>[];
  for (var r = startRow; r < endRow; r++) {
    final row = <String>[];
    for (var c = startCol; c < endCol; c++) {
      final raw = sheet.cell(r, c);
      row.add(raw?.toString() ?? '');
    }
    grid.add(row);
  }
  return grid;
}
