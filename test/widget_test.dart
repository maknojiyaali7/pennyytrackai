import 'package:flutter_test/flutter_test.dart';
import 'package:pennyytrackai/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PennyTrackApp());
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('PennyTrack AI'), findsWidgets);
  });
}
