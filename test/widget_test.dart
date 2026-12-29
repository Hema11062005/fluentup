
import 'package:flutter_test/flutter_test.dart';
import 'package:fluentup/main.dart';

void main() {
  testWidgets('FluentUp displays onboarding', (WidgetTester tester) async {
    await tester.pumpWidget(const FluentUpApp());

    expect(find.text('FluentUp'), findsOneWidget);
  });
}
