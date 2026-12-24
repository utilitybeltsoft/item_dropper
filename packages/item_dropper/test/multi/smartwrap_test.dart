import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/multi/smartwrap.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final wide in [false, true]) {
      testWidgets(
        'first-row insets leave later rows full width: $direction wide=$wide',
        (tester) async {
          const keys = [
            ValueKey('a'),
            ValueKey('b'),
            ValueKey('c'),
            ValueKey('d'),
            ValueKey('input'),
          ];
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 300,
                    child: SmartWrapWithFlexibleLast(
                      textDirection: direction,
                      spacing: 10,
                      runSpacing: 5,
                      firstRowStartInset: 40,
                      firstRowEndInset: 60,
                      firstRowMinHeight: 40,
                      minRemainingWidthForSameRow: 50,
                      children: [
                        const SizedBox(
                          key: ValueKey('a'),
                          width: 90,
                          height: 20,
                        ),
                        const SizedBox(
                          key: ValueKey('b'),
                          width: 90,
                          height: 20,
                        ),
                        SizedBox(
                          key: keys[2],
                          width: wide ? 250 : 130,
                          height: 20,
                        ),
                        if (!wide)
                          const SizedBox(
                            key: ValueKey('d'),
                            width: 130,
                            height: 20,
                          ),
                        const SizedBox(
                          key: ValueKey('input'),
                          width: double.infinity,
                          height: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          final rects = [
            for (final key in keys.where((key) => !wide || key != keys[3]))
              tester.getRect(find.byKey(key)),
          ];
          expect(rects[0].top, 10);
          expect(rects[1].top, 10);
          expect(rects[2].top, 45);
          expect(rects[2].width, wide ? 250 : 130);
          if (!wide) expect(rects[3].top, 45);
          expect(rects.last.top, 70);
          expect(rects.last.width, 300);
          if (direction == TextDirection.ltr) {
            expect(rects[0].left, 40);
            expect(rects[2].left, 0);
          } else {
            expect(rects[0].right, 260);
            expect(rects[2].right, 300);
          }
          final wrap = find.byType(SmartWrapWithFlexibleLast);
          final box = tester.renderObject<RenderBox>(wrap);
          expect(
            box.getDryLayout(const BoxConstraints.tightFor(width: 300)),
            tester.getSize(wrap),
          );
          expect(tester.getSize(wrap).height, 90);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'first-row reservations can change without replacing the render object',
    (tester) async {
      Widget demo(double end) => MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: SmartWrapWithFlexibleLast(
              firstRowEndInset: end,
              spacing: 10,
              runSpacing: 5,
              children: const [
                SizedBox(width: 80, height: 20),
                SizedBox(width: 80, height: 20),
                SizedBox(key: ValueKey('third'), width: 80, height: 20),
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(demo(0));
      final box = tester.renderObject(find.byType(SmartWrapWithFlexibleLast));
      final top = tester.getTopLeft(find.byKey(const ValueKey('third'))).dy;
      await tester.pumpWidget(demo(60));
      expect(
        tester.renderObject(find.byType(SmartWrapWithFlexibleLast)),
        same(box),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('third'))).dy,
        top + 25,
      );
      await tester.pumpWidget(demo(0));
      expect(tester.getTopLeft(find.byKey(const ValueKey('third'))).dy, top);
    },
  );

  group('SmartWrapWithFlexibleLast', () {
    testWidgets('vertically centers children within the same row', (
      tester,
    ) async {
      const shortKey = ValueKey('short');
      const tallKey = ValueKey('tall');
      const lastKey = ValueKey('last');

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 300,
                child: SmartWrapWithFlexibleLast(
                  spacing: 10,
                  minRemainingWidthForSameRow: 10,
                  children: [
                    SizedBox(key: shortKey, width: 40, height: 20),
                    SizedBox(key: tallKey, width: 40, height: 60),
                    SizedBox(key: lastKey, width: 40, height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final shortTop = tester.getTopLeft(find.byKey(shortKey)).dy;
      final tallTop = tester.getTopLeft(find.byKey(tallKey)).dy;
      final lastTop = tester.getTopLeft(find.byKey(lastKey)).dy;

      expect(shortTop, tallTop + 20);
      expect(lastTop, tallTop + 20);
    });

    testWidgets('vertically centers children in wrapped rows', (tester) async {
      const firstKey = ValueKey('first');
      const secondKey = ValueKey('second');
      const lastKey = ValueKey('last');

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 90,
                child: SmartWrapWithFlexibleLast(
                  spacing: 10,
                  runSpacing: 5,
                  minRemainingWidthForSameRow: 30,
                  children: [
                    SizedBox(key: firstKey, width: 80, height: 20),
                    SizedBox(key: secondKey, width: 40, height: 60),
                    SizedBox(key: lastKey, width: 20, height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final secondTop = tester.getTopLeft(find.byKey(secondKey)).dy;
      final lastTop = tester.getTopLeft(find.byKey(lastKey)).dy;

      expect(lastTop, secondTop + 20);
    });
  });
}
