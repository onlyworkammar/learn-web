import 'package:flutter_test/flutter_test.dart';
import 'package:screen_shot_web/main.dart';
import 'package:screen_shot_web/screens/login_screen.dart';

void main() {
  testWidgets('App smoke test - verifies login screen loads', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the login screen is loaded by checking for the welcome header text.
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
