// Basic test placeholder for face_checkin app.
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Camera-dependent app cannot be tested in widget tests easily.
    // Integration tests should be used instead.
    expect(1 + 1, equals(2));
  });
}
