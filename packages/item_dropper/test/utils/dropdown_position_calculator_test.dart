import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/utils/dropdown_position_calculator.dart';

void main() {
  DropdownPositionResult position({
    double top = 560,
    double fieldHeight = 40,
    double maximumHeight = 200,
    double windowHeight = 800,
    EdgeInsets viewInsets = EdgeInsets.zero,
    EdgeInsets padding = EdgeInsets.zero,
  }) => DropdownPositionCalculator.calculateFromGeometry(
    inputFieldScreenPos: Offset(70, top),
    inputFieldHeight: fieldHeight,
    maxDropdownHeight: maximumHeight,
    windowHeight: windowHeight,
    viewInsets: viewInsets,
    padding: padding,
  );

  void expectPosition(
    DropdownPositionResult result, {
    required bool below,
    required double height,
    required double offset,
  }) {
    expect(result.shouldShowBelow, below);
    expect(result.constrainedMaxHeight, height);
    expect(result.offset, Offset(0, offset));
  }

  group('placement boundaries', () {
    test('exactly enough space below uses below placement', () {
      expectPosition(position(), below: true, height: 200, offset: 44);
    });

    test('fractionally less space below switches above', () {
      expectPosition(
        position(top: 560.01),
        below: false,
        height: 200,
        offset: -204,
      );
    });

    test('extra space below does not exceed the requested height', () {
      expectPosition(position(top: 100), below: true, height: 200, offset: 44);
    });

    test(
      'field height participates in available space and follower offset',
      () {
        expectPosition(
          position(fieldHeight: 39),
          below: true,
          height: 200,
          offset: 43,
        );
        expectPosition(
          position(fieldHeight: 41),
          below: false,
          height: 200,
          offset: -204,
        );
      },
    );

    for (final insets in [
      (
        name: 'keyboard',
        view: const EdgeInsets.only(bottom: 1),
        padding: EdgeInsets.zero,
      ),
      (
        name: 'bottom safe area',
        view: EdgeInsets.zero,
        padding: const EdgeInsets.only(bottom: 1),
      ),
      (
        name: 'combined keyboard and safe area',
        view: const EdgeInsets.only(bottom: 100),
        padding: const EdgeInsets.only(bottom: 20),
      ),
    ]) {
      test('${insets.name} reduces available space below', () {
        expectPosition(
          position(viewInsets: insets.view, padding: insets.padding),
          below: false,
          height: 200,
          offset: -204,
        );
      });
    }

    test('combined bottom insets retain the exact-fit boundary', () {
      expectPosition(
        position(
          top: 440,
          viewInsets: const EdgeInsets.only(bottom: 100),
          padding: const EdgeInsets.only(bottom: 20),
        ),
        below: true,
        height: 200,
        offset: 44,
      );
    });

    test('neither side fits: use the larger space below', () {
      expectPosition(
        position(
          top: 100,
          windowHeight: 300,
          padding: const EdgeInsets.only(top: 24),
        ),
        below: true,
        height: 160,
        offset: 44,
      );
    });

    test('neither side fits: use the larger space above', () {
      expectPosition(
        position(
          top: 270,
          windowHeight: 500,
          maximumHeight: 300,
          padding: const EdgeInsets.only(top: 24),
        ),
        below: false,
        height: 246,
        offset: -250,
      );
    });

    test(
      'wrapped field near top keeps a visible popup when full rows do not fit',
      () {
        expectPosition(
          position(
            top: 0,
            fieldHeight: 154,
            maximumHeight: 462,
            windowHeight: 600,
          ),
          below: true,
          height: 446,
          offset: 158,
        );
      },
    );

    for (final top in [24.0, 10.0, -10.0]) {
      test('no usable space above at field top $top uses space below', () {
        expectPosition(
          position(
            top: top,
            windowHeight: 200,
            padding: const EdgeInsets.only(top: 24),
          ),
          below: true,
          height: 160 - top,
          offset: 44,
        );
      });
    }

    test('field below the viewport still caps above height at the maximum', () {
      expectPosition(
        position(top: 900),
        below: false,
        height: 200,
        offset: -204,
      );
    });

    test('zero requested height is supported at the bottom edge', () {
      expectPosition(
        position(top: 760, maximumHeight: 0),
        below: true,
        height: 0,
        offset: 44,
      );
    });
  });

  testWidgets(
    'existing entry point reads current MediaQuery and screen position',
    (tester) async {
      final fieldKey = GlobalKey();
      for (final windowHeight in [800.0, 300.0]) {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: Size(800, windowHeight),
              viewInsets: const EdgeInsets.only(bottom: 300),
              padding: const EdgeInsets.only(top: 24, bottom: 20),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  Positioned(
                    left: 70,
                    top: 100,
                    child: SizedBox(key: fieldKey, width: 200, height: 40),
                  ),
                ],
              ),
            ),
          ),
        );
        final context = fieldKey.currentContext!;
        final box = context.findRenderObject()! as RenderBox;
        expect(box.localToGlobal(Offset.zero), const Offset(70, 100));
        expectPosition(
          DropdownPositionCalculator.calculate(
            context: context,
            inputBox: box,
            inputFieldHeight: box.size.height,
            maxDropdownHeight: 300,
          ),
          below: windowHeight == 800,
          height: windowHeight == 800 ? 300 : 76,
          offset: windowHeight == 800 ? 44 : -80,
        );
      }
    },
  );
}
