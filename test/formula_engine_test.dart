import 'package:flutter_test/flutter_test.dart';
import 'package:smart_office_pro/core/formula_engine.dart';
import 'package:smart_office_pro/core/ooxml.dart';

void main() {
  test('SUM/IF and comparison operators', () {
    final e = FormulaEngine({'A1': 10, 'A2': 20, 'A3': 30});
    expect(e.eval('=SUM(A1:A2)'), 30);
    expect(e.eval('=sum(a1:a3)'), 60);
    expect(e.eval('=AVERAGE(A1:A3)'), 20);
    expect(e.eval('=COUNT(A1:A3)'), 3);
    expect(e.eval('=MIN(A1:A3)'), 10);
    expect(e.eval('=MAX(A1:A3)'), 30);
    expect(e.eval('=IF(A1>5,1,0)'), 1);
    expect(e.eval('=IF(A1 > 100, 1, 0)'), 0);
    expect(e.eval('=IF(A1 < 5, 1, 2)'), 2);
    expect(e.eval('=IF(A1=10, 7, 9)'), 7);
    expect(e.eval('=IF(A1<>10, 7, 9)'), 9);
    expect(e.eval('=2^3 + (A2 - A1) * 2'), 28);
  });

  test('makeDocx creates valid zip bytes', () {
    final bytes = makeDocx(['SMART OFFICE PRO', 'مستند عربي RTL للاختبار']);
    expect(bytes.length, greaterThan(100));
    expect(bytes[0], 0x50); // 'P'
    expect(bytes[1], 0x4B); // 'K'
  });
}
