import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:share_plus/share_plus.dart';

/// Saves or sends an Excel file.
class ExcelExport {
  /// Opens the share sheet, where the file can be saved or sent. This needs no
  /// storage permission. Browsers download the file.
  Future<void> share({
    required String fileName,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    final name = '${fileName.replaceAll(RegExp(r'[^\w -]'), '_')}.xlsx';
    await Share.shareXFiles(
      [
        XFile.fromData(
          buildWorkbook(headers, rows),
          name: name,
          mimeType: 'application/vnd.openxmlformats-officedocument'
              '.spreadsheetml.sheet',
        ),
      ],
      fileNameOverrides: [name],
    );
  }
}

/// Every cell is text, so phone numbers keep their zeros and nothing a user
/// typed can run as a formula.
Uint8List buildWorkbook(List<String> headers, List<List<String>> rows) {
  final workbook = Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in [headers, ...rows]) {
    sheet.appendRow([for (final value in row) TextCellValue(value)]);
  }
  return Uint8List.fromList(workbook.encode()!);
}
