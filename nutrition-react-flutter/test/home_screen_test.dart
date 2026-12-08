import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrition_react/main.dart';

void main() {
  // Chat is Column + Expanded: it needs a bounded height, but HomeScreen used
  // to put every tab inside a SingleChildScrollView (unbounded), so the tab
  // threw a layout error and rendered blank.
  for (final width in [400.0, 1000.0]) {
    testWidgets('chat tab renders its input at ${width.toInt()}px wide',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.tap(find.text('Chat').last);
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.getSize(find.byType(TextField)).height, greaterThan(0));
    });
  }
}
