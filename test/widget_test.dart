import 'package:flutter_test/flutter_test.dart';
import 'package:gatepass_app/main.dart';

void main() {
  testWidgets('GatePass App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const GatePassApp());
  });
}
