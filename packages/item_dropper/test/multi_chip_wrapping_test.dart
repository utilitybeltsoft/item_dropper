import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/multi/smartwrap.dart';

import 'support/material_tooltip_finder.dart';

const _states = [
  ItemDropperItem(value: 'AK', label: 'Alaska'),
  ItemDropperItem(value: 'IA', label: 'Iowa'),
  ItemDropperItem(value: 'CA', label: 'California'),
  ItemDropperItem(value: 'NE', label: 'Nebraska'),
  ItemDropperItem(value: 'AZ', label: 'Arizona'),
];
Widget _demo({
  TextDirection direction = TextDirection.ltr,
  bool search = false,
  double width = 500,
  bool clear = true,
  ValueChanged<List<ItemDropperItem<String>>>? onChanged,
}) => MaterialApp(
  home: Directionality(
    textDirection: direction,
    child: Scaffold(
      body: Center(
        child: MultiItemDropper<String>(
          items: _states,
          selectedItems: _states,
          onChanged: onChanged ?? (_) {},
          showClearButton: clear,
          typingMode: search
              ? ItemDropperTypingMode.searchButton
              : ItemDropperTypingMode.typing,
          sizing: ItemDropperSizing(width: width),
        ),
      ),
    ),
  ),
);
List<Rect> _chipRects(WidgetTester tester) {
  final children = tester
      .widget<SmartWrapWithFlexibleLast>(find.byType(SmartWrapWithFlexibleLast))
      .children;
  return [
    for (final child in children.take(_states.length))
      tester.getRect(find.byKey(child.key!)),
  ];
}

void main() {
  for (final direction in TextDirection.values) {
    for (final search in [false, true]) {
      testWidgets('Nebraska shares California row: $direction search=$search', (
        tester,
      ) async {
        await tester.pumpWidget(_demo(direction: direction, search: search));
        await tester.pumpAndSettle();
        final chips = _chipRects(tester);
        expect(chips[0].top, chips[1].top);
        expect(chips[2].top, greaterThan(chips[0].top));
        expect(
          chips[3].top,
          chips[2].top,
          reason: 'Later rows must reclaim first-row button space.',
        );
        expect(chips[4].top, greaterThan(chips[3].top));
        expect(tester.getRect(find.byType(TextField)).top, chips[4].top);
        final clear = tester.getRect(
          find.widgetWithIcon(IconButton, Icons.clear),
        );
        if (direction == TextDirection.ltr) {
          expect(chips[1].right, lessThanOrEqualTo(clear.left));
          expect(chips[3].right, greaterThan(clear.left));
        } else {
          expect(chips[1].left, greaterThanOrEqualTo(clear.right));
          expect(chips[3].left, lessThan(clear.right));
        }
        if (search) {
          final keyboard = tester.getRect(
            find.widgetWithIcon(IconButton, Icons.keyboard_outlined),
          );
          expect(chips.every((chip) => !chip.overlaps(keyboard)), isTrue);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('remove button works in reclaimed second-row space', (
    tester,
  ) async {
    List<ItemDropperItem<String>>? selection;
    await tester.pumpWidget(_demo(onChanged: (items) => selection = items));
    await tester.pumpAndSettle();
    final remove = find
        .ancestor(
          of: byMaterialTooltip('Remove Nebraska'),
          matching: find.byType(GestureDetector),
        )
        .first;
    final button = tester.getRect(remove);
    final clear = tester.getRect(find.widgetWithIcon(IconButton, Icons.clear));
    final point = button.bottomRight - const Offset(2, 2);
    expect(point.dx, greaterThan(clear.left));
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    expect(selection!.map((item) => item.value), ['AK', 'IA', 'CA', 'AZ']);
    expect(
      find.descendant(
        of: find.byType(SmartWrapWithFlexibleLast),
        matching: find.text('Nebraska'),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('narrow search field gives chips room below its controls', (
    tester,
  ) async {
    await tester.pumpWidget(_demo(search: true, width: 180));
    await tester.pumpAndSettle();
    final chips = _chipRects(tester);
    final keyboard = tester.getRect(
      find.widgetWithIcon(IconButton, Icons.keyboard_outlined),
    );
    final clear = tester.getRect(find.widgetWithIcon(IconButton, Icons.clear));
    expect(chips.first.top, greaterThanOrEqualTo(clear.bottom));
    expect(
      chips.every((chip) => !chip.overlaps(keyboard) && !chip.overlaps(clear)),
      isTrue,
    );
    expect(tester.getSize(find.byType(TextField)).width, greaterThan(100));
    expect(tester.takeException(), isNull);
  });
  for (final search in [false, true]) {
    testWidgets(
      'resizing and changing buttons preserve editing: search=$search',
      (tester) async {
        await tester.pumpWidget(_demo(search: search));
        await tester.pumpAndSettle();
        if (search) {
          await tester.tap(find.byIcon(Icons.keyboard_outlined));
        } else {
          await tester.tap(find.byType(TextField));
        }
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'query');
        await tester.pumpAndSettle();
        final before = tester.widget<TextField>(find.byType(TextField));
        final chips = tester
            .widget<SmartWrapWithFlexibleLast>(
              find.byType(SmartWrapWithFlexibleLast),
            )
            .children
            .take(_states.length)
            .toList();
        final elements = [
          for (final chip in chips) tester.element(find.byKey(chip.key!)),
        ];
        for (final width in [600.0, 420.0, 500.0]) {
          await tester.pumpWidget(
            _demo(search: search, width: width, clear: width == 500),
          );
          await tester.pumpAndSettle();
          final after = tester.widget<TextField>(find.byType(TextField));
          expect(after.controller, same(before.controller));
          expect(after.controller!.text, 'query');
          expect(after.focusNode, same(before.focusNode));
          expect(after.focusNode!.hasFocus, isTrue);
          for (var i = 0; i < chips.length; i++) {
            expect(
              tester.element(find.byKey(chips[i].key!)),
              same(elements[i]),
            );
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
