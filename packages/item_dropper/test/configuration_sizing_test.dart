import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _border = BoxDecoration(border: Border.fromBorderSide(BorderSide()));
const _items = [
  ItemDropperItem(value: 1, label: 'One'),
  ItemDropperItem(value: 2, label: 'Two'),
];
Widget _demo(
  bool multi, {
  double font = 14,
  double? popupFont,
  double scale = 1,
  double baseContentHeight = 48,
  bool showClear = true,
  bool showArrow = true,
  double? rowHeight,
  TextStyle? header,
  ItemDropperSearch<int>? search,
  List<ItemDropperRow<int>> items = _items,
}) {
  final sizing = ItemDropperSizing(
    width: 500,
    baseContentHeight: baseContentHeight,
    itemHeight: rowHeight,
  );
  final style = ItemDropperStyle(
    fieldTextStyle: TextStyle(fontSize: font),
    fieldDecoration: _border,
    popupTextStyle: popupFont == null ? null : TextStyle(fontSize: popupFont),
    popupGroupHeaderStyle: header,
  );
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Scaffold(
      body: Center(
        child: multi
            ? MultiItemDropper<int>(
                items: items,
                showClearButton: showClear,
                showDropdownPositionIcon: showArrow,
                onChanged: (_) {},
                search: search,
                typingMode: ItemDropperTypingMode.typing,
                sizing: sizing,
                style: style,
              )
            : SingleItemDropper<int>(
                items: items,
                showClearButton: showClear,
                showDropdownPositionIcon: showArrow,
                onChanged: (_) {},
                search: search,
                typingMode: ItemDropperTypingMode.typing,
                sizing: sizing,
                style: style,
              ),
      ),
    ),
  );
}

Finder get _field =>
    find.byWidgetPredicate((w) => w is Container && w.decoration == _border);
Finder get _list => find.descendant(
  of: find.byType(CompositedTransformFollower),
  matching: find.byType(ListView),
);
void main() {
  test('base content height must be finite and at least 24', () {
    for (final value in [-1.0, 0.0, 23.99, double.infinity, double.nan]) {
      expect(
        () => ItemDropperSizing(baseContentHeight: value),
        throwsAssertionError,
      );
    }
  });

  testWidgets(
    'resizing existing chips remeasures the field and control targets',
    (tester) async {
      const chipDecoration = BoxDecoration(color: Colors.teal);
      final chip = find.byWidgetPredicate(
        (w) => w is Container && w.decoration == chipDecoration,
      );
      final remove = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Remove One',
      );
      for (final height in [48.0, 36.0, 24.0, 60.0, 36.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MultiItemDropper<int>(
                items: _items,
                selectedItems: [_items.first],
                onChanged: (_) {},
                selectedChipDecoration: chipDecoration,
                typingMode: ItemDropperTypingMode.searchButton,
                sizing: ItemDropperSizing(
                  width: 500,
                  baseContentHeight: height,
                ),
                style: const ItemDropperStyle(fieldDecoration: _border),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('One'), findsOneWidget);
        expect(tester.getSize(chip).height, height);
        // The chip has four pixels of gutter and a one-pixel border on each side.
        expect(tester.getSize(_field).height, height + 10);
        final target = Size.square(height.clamp(24.0, 48.0));
        expect(tester.getSize(remove), target);
        for (final icon in [
          Icons.keyboard_outlined,
          Icons.clear,
          Icons.arrow_drop_down,
        ]) {
          expect(tester.getSize(find.widgetWithIcon(IconButton, icon)), target);
        }
      }
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(chip, findsNothing);
      expect(tester.getSize(_field).height, 38);
    },
  );

  test('rejects invalid explicit row and popup heights', () {
    for (final value in [-1.0, 0.0, double.infinity, double.nan]) {
      expect(() => ItemDropperSizing(itemHeight: value), throwsAssertionError);
      expect(
        () => ItemDropperSizing(maxDropdownHeight: value),
        throwsAssertionError,
      );
    }
  });

  for (final multi in [false, true]) {
    testWidgets('input adjusts to clear and arrow visibility: multi=$multi', (
      tester,
    ) async {
      const target = 36.0;
      Future<double> inputWidth({
        bool clear = false,
        bool arrow = false,
      }) async {
        await tester.pumpWidget(
          _demo(
            multi,
            baseContentHeight: target,
            showClear: clear,
            showArrow: arrow,
          ),
        );
        await tester.pumpAndSettle();
        for (final (icon, visible) in [
          (Icons.clear, clear),
          (Icons.arrow_drop_down, arrow),
        ]) {
          final button = find.widgetWithIcon(IconButton, icon);
          expect(button, visible ? findsOneWidget : findsNothing);
          if (visible) {
            expect(tester.getSize(button), const Size.square(target));
          }
        }
        return tester.getSize(find.byType(EditableText)).width;
      }

      final one = await inputWidth(clear: true);
      expect(await inputWidth(arrow: true), one);
      expect(
        await inputWidth(clear: true, arrow: true),
        closeTo(one - target, 0.01),
      );
      // InputDecorator also changes its trailing padding without a suffix.
      expect(await inputWidth(), greaterThan(one));
    });

    testWidgets(
      'a fixed popup row height leaves field height unchanged: multi=$multi',
      (tester) async {
        for (final height in [36.0, 48.0]) {
          await tester.pumpWidget(_demo(multi, baseContentHeight: height));
          await tester.pumpAndSettle();
          final automaticFieldHeight = tester.getSize(_field).height;
          await tester.pumpWidget(
            _demo(multi, baseContentHeight: height, rowHeight: 64),
          );
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(tester.getSize(_field).height, automaticFieldHeight);
          expect(tester.widget<ListView>(_list).itemExtent, 64);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'changing content height and font preserves the editing session: multi=$multi',
      (tester) async {
        await tester.pumpWidget(_demo(multi));
        await tester.tap(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'O');
        await tester.pumpAndSettle();
        final input = tester.widget<TextField>(find.byType(TextField));
        for (final (base, font) in [
          (36.0, 14.0),
          (24.0, 14.0),
          (60.0, 14.0),
          (36.0, 21.0),
          (36.0, 14.0),
        ]) {
          await tester.pumpWidget(
            _demo(multi, baseContentHeight: base, font: font),
          );
          await tester.pumpAndSettle();
          final height = base * font / 14 + 2;
          expect(tester.getSize(_field).height, height);
          expect(tester.widget<ListView>(_list).itemExtent, height);
          expect(
            tester.getRect(_list).top,
            closeTo(tester.getRect(_field).bottom + 4, 0.01),
          );
          final next = tester.widget<TextField>(find.byType(TextField));
          expect(next.controller, same(input.controller));
          expect(next.controller!.text, 'O');
          expect(next.focusNode, same(input.focusNode));
          expect(next.focusNode!.hasFocus, isTrue);
          expect(tester.takeException(), isNull);
        }
      },
    );
    testWidgets(
      'field and popup each scale the base with their own font: multi=$multi',
      (tester) async {
        await tester.pumpWidget(
          _demo(multi, baseContentHeight: 36, font: 7, popupFont: 14),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).height, 26);
        expect(tester.widget<ListView>(_list).itemExtent, 38);
        await tester.pumpWidget(
          _demo(multi, baseContentHeight: 36, font: 7, popupFont: 14, scale: 2),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).height, 38);
        expect(tester.widget<ListView>(_list).itemExtent, 74);
      },
    );
    testWidgets(
      'header typography grows automatic rows but not explicit extents: multi=$multi',
      (tester) async {
        for (final extent in [null, 40.0]) {
          await tester.pumpWidget(
            _demo(
              multi,
              header: const TextStyle(fontSize: 40),
              rowHeight: extent,
              items: const [
                ItemDropperGroupHeader(label: 'Group'),
                ..._items,
              ],
            ),
          );
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(
            tester.widget<ListView>(_list).itemExtent,
            extent ?? closeTo(48 * 40 / 14 + 2, .01),
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
    testWidgets(
      'unused highlight styling does not enlarge rows: multi=$multi',
      (tester) async {
        await tester.pumpWidget(
          _demo(
            multi,
            search: ItemDropperSearch(
              filter: (item, query) => true,
              highlightMatches: true,
              matchHighlightStyle: const TextStyle(fontSize: 40),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'zz');
        await tester.pumpAndSettle();
        expect(tester.widget<ListView>(_list).itemExtent, 50);
      },
    );
    testWidgets(
      'highlight typography updates row height and keyboard scrolling: multi=$multi',
      (tester) async {
        await tester.pumpWidget(
          _demo(
            multi,
            items: const [
              ..._items,
              ItemDropperItem(value: 3, label: 'Only'),
              ItemDropperItem(value: 4, label: 'Once'),
            ],
            search: const ItemDropperSearch(
              highlightMatches: true,
              matchHighlightStyle: TextStyle(fontSize: 40),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(tester.widget<ListView>(_list).itemExtent, 50);
        await tester.enterText(find.byType(TextField), 'On');
        await tester.pumpAndSettle();
        final list = tester.widget<ListView>(_list);
        final height = list.itemExtent!;
        expect(height, closeTo(48 * 40 / 14 + 2, .01));

        // The larger matches leave room for just one row in the popup.
        for (var i = 0; i < 2; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
        }
        final scroll = list.controller!;
        expect(
          scroll.offset,
          closeTo(2 * height - scroll.position.viewportDimension, .01),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
