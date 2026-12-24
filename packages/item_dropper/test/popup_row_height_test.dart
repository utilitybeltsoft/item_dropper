import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _decoration = BoxDecoration(
  color: Colors.white,
  border: Border.fromBorderSide(BorderSide(color: Colors.blue)),
);
final _items = List.generate(
  30,
  (i) => ItemDropperItem(value: i, label: 'Item $i'),
);
final _field = find.byWidgetPredicate(
  (w) => w is Container && identical(w.decoration, _decoration),
);
final _list = find.descendant(
  of: find.byType(CompositedTransformFollower),
  matching: find.byType(ListView),
);

Widget _dropdown(
  bool multi,
  ItemDropperController controller, {
  double fieldFont = 14,
  double popupFont = 14,
  double? itemHeight,
  BoxDecoration decoration = _decoration,
}) => multi
    ? MultiItemDropper<int>(
        items: _items,
        controller: controller,
        typingMode: ItemDropperTypingMode.typing,
        onChanged: (_) {},
        sizing: ItemDropperSizing(
          width: 300,
          itemHeight: itemHeight,
          maxDropdownHeight: 200,
        ),
        style: ItemDropperStyle(
          fieldDecoration: decoration,
          fieldTextStyle: TextStyle(fontSize: fieldFont),
          popupTextStyle: TextStyle(fontSize: popupFont),
        ),
      )
    : SingleItemDropper<int>(
        items: _items,
        controller: controller,
        typingMode: ItemDropperTypingMode.typing,
        onChanged: (_) {},
        sizing: ItemDropperSizing(
          width: 300,
          itemHeight: itemHeight,
          maxDropdownHeight: 200,
        ),
        style: ItemDropperStyle(
          fieldDecoration: decoration,
          fieldTextStyle: TextStyle(fontSize: fieldFont),
          popupTextStyle: TextStyle(fontSize: popupFont),
        ),
      );

void main() {
  for (final multi in [false, true]) {
    testWidgets(
      'field typography changes preserve explicit popup typography: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        for (final font in [14.0, 28.0, 40.0]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: _dropdown(multi, controller, fieldFont: font),
              ),
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          expect(tester.widget<ListView>(_list).itemExtent, 50);
          expect(
            tester.getSize(_field).height,
            closeTo(font * 48 / 14 + 2, .01),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('rows follow changed field borders: multi=$multi', (
      tester,
    ) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      var decoration = _decoration;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, update) {
                rebuild = update;
                return _dropdown(multi, controller, decoration: decoration);
              },
            ),
          ),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      final original = tester.widget<ListView>(_list).itemExtent!;
      rebuild(
        () => decoration = BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.blue, width: 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<ListView>(_list).itemExtent, original + 14);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keyboard scrolling uses inherited row height: multi=$multi', (
      tester,
    ) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: _dropdown(multi, controller))),
      );
      controller.open();
      await tester.pumpAndSettle();
      for (var i = 0; i < 10; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.pumpAndSettle();
      final row = find
          .ancestor(of: find.text('Item 9'), matching: find.byType(InkWell))
          .first;
      final rowRect = tester.getRect(row);
      final viewport = tester.getRect(_list);
      expect(rowRect.top, greaterThanOrEqualTo(viewport.top - 0.01));
      expect(rowRect.bottom, lessThanOrEqualTo(viewport.bottom + 0.01));
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('wrapped multi field leaves rows sized to their font', (
    tester,
  ) async {
    final controller = ItemDropperController();
    addTearDown(controller.dispose);
    List<ItemDropperItem<int>>? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MultiItemDropper<int>(
            items: _items,
            selectedItems: _items.take(3).toList(),
            controller: controller,
            onChanged: (value) => selected = value,
            sizing: ItemDropperSizing(width: 180, maxDropdownHeight: 120),
            style: ItemDropperStyle(fieldDecoration: _decoration),
          ),
        ),
      ),
    );
    controller.open();
    await tester.pumpAndSettle();
    final height = tester.getSize(_field).height;
    expect(height, greaterThan(120));
    expect(tester.widget<ListView>(_list).itemExtent, 50);
    expect(tester.getSize(_list).height, greaterThan(0));
    expect(tester.getSize(_list).height, lessThanOrEqualTo(120));
    await tester.tapAt(tester.getTopLeft(_list) + const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(selected!.map((item) => item.value), [0, 1, 2, 3]);
    expect(tester.takeException(), isNull);
  });
}
