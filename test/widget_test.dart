import 'package:flutter_test/flutter_test.dart';
import 'package:smart_office_pro/main.dart';

void main() {
  testWidgets('SmartOfficePro renders home modules', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartOfficePro());
    expect(find.text('SMART OFFICE PRO'), findsOneWidget);
    expect(find.text('Smart Writer'), findsOneWidget);
    expect(find.text('Smart Sheets'), findsOneWidget);
    expect(find.text('Smart Slides'), findsOneWidget);
    expect(find.text('Smart PDF'), findsOneWidget);
  });
}
