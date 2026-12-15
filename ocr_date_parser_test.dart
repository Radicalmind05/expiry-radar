import 'package:flutter_test/flutter_test.dart';
import 'package:unified_expiry_radar/services/ocr_date_parser.dart';

void main() {
  final now = DateTime(2026, 1, 1);
  test('respects date order', () {
    expect(parseDates('EXP 05/06/2027', dmy: true, now: now).single.month, 6);
    expect(parseDates('EXP 05/06/2027', dmy: false, now: now).single.month, 5);
  });
  test('month only gets a 2 day buffer', () {
    expect(parseDates('BEST BEFORE MAR 2027', dmy: true, now: now).single.day, 29);
  });
  test('ignores past and impossible dates', () {
    expect(parseDates('MFD 01/01/2020 31/02/2027', dmy: true, now: now), isEmpty);
  });
}
