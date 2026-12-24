import 'package:blood_donor/core/excel_export.dart';
import 'package:blood_donor/core/utils/dates.dart';
import 'package:excel_community/excel_community.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('age counts from the birthday', () {
    expect(ageOn('2000-03-05', DateTime(2024, 3, 5)), 24);
    expect(ageOn('2000-03-06', DateTime(2024, 3, 5)), 23);
    expect(ageOn('', DateTime(2024)), isNull);
  });

  test('Excel cells are plain text', () {
    final bytes = buildWorkbook(
      ['Name', 'Phone'],
      [
        ['=1+1', '0987654321'],
      ],
    );
    final sheet = Excel.decodeBytes(bytes).tables.values.single;
    expect(sheet.rows, hasLength(2));
    final row = sheet.rows.last.map((cell) => cell!.value);
    expect(row, everyElement(isA<TextCellValue>()));
    expect(row.map((value) => '$value'), ['=1+1', '0987654321']);
  });
}
