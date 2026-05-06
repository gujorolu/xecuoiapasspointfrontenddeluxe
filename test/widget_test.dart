import 'package:flutter_test/flutter_test.dart';
import 'package:xecuoiapasspointfrontenddeluxe/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const XecuoiaApp());
    expect(find.text('XECUOIA'), findsOneWidget);
  });
}
