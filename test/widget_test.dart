import 'package:flutter_test/flutter_test.dart';
import 'package:women/main.dart';

void main() {
  testWidgets('SafeHer app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SafeHerApp());

    // Verify app renders without errors
    expect(find.text('SafeHer'), findsOneWidget);
  });
}
