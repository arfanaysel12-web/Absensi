import 'package:flutter_test/flutter_test.dart';

import 'package:attendify/main.dart';

void main() {
  testWidgets('App renders then navigates to login', (WidgetTester tester) async {
    await tester.pumpWidget(const AttendifyApp());
    expect(find.text('Attendify'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('Selamat Datang'), findsOneWidget);
  });
}
