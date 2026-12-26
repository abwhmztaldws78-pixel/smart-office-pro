import 'package:flutter_test/flutter_test.dart';
import 'package:smart_office_pro/main.dart';

void main() {
  testWidgets('Home module cards respond to taps and navigate', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartOfficePro());

    // Tap Smart Writer
    await tester.tap(find.text('Smart Writer'));
    await tester.pumpAndSettle();
    expect(find.text('عنوان المستند'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Tap Smart Sheets
    await tester.tap(find.text('Smart Sheets'));
    await tester.pumpAndSettle();
    expect(find.text('60'), findsOneWidget); // =SUM(A1:A3)
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Tap Smart Slides
    await tester.tap(find.text('Smart Slides'));
    await tester.pumpAndSettle();
    expect(find.text('عنوان الشريحة'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Tap Smart PDF
    await tester.tap(find.text('Smart PDF'));
    await tester.pumpAndSettle();
    expect(find.text('أدوات PDF المحلية'), findsOneWidget);
    await tester.tap(find.byTooltip('إنشاء PDF'));
    await tester.pumpAndSettle();
    expect(find.text('إنشاء ملف PDF جديد'), findsOneWidget);
  });
}
