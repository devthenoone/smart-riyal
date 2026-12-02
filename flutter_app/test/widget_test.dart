import 'package:flutter_test/flutter_test.dart';

import 'package:smart_riyal/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartRiyalApp());
    // App builds without throwing
    expect(tester.takeException(), isNull);
  });
}
