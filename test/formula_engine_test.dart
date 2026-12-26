import 'dart:io';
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

  test('DOCX/XLSX/PPTX round-trip', () {
    final docx = makeDocx(['SMART OFFICE PRO', 'مستند عربي RTL للاختبار']);
    expect(readDocx(docx), ['SMART OFFICE PRO', 'مستند عربي RTL للاختبار']);

    final xlsx = makeXlsx({'A1': '10', 'A2': '20', 'A3': '=SUM(A1:A2)', 'B1': 'مرحبا'});
    expect(readXlsx(xlsx), {'A1': '10', 'A2': '20', 'A3': '=SUM(A1:A2)', 'B1': 'مرحبا'});

    final pptx = makePptx([SlideItem(title: 'العنوان', body: 'سطر أول\nسطر ثاني')]);
    final loadedSlides = readPptx(pptx);
    expect(loadedSlides.length, 1);
    expect(loadedSlides.first.title, 'العنوان');
    expect(loadedSlides.first.body, contains('سطر أول'));
  });

  test('Sample office files parse correctly', () {
    final docx = readDocx(File('samples/test_arabic.docx').readAsBytesSync());
    expect(docx.join(' '), contains('SMART OFFICE PRO'));

    final xlsx = readXlsx(File('samples/test_formula.xlsx').readAsBytesSync());
    expect(xlsx['A3'], '=SUM(A1:A2)');

    final pptx = readPptx(File('samples/test_slides.pptx').readAsBytesSync());
    expect(pptx.length, 1);
    expect(pptx.first.title, contains('SMART OFFICE PRO'));
  });
}
