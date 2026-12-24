import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const List<ItemDropperRow<int>> _items = [
  ItemDropperGroupHeader(label: 'Numbers'),
  ItemDropperItem(value: 1, label: 'One'),
  ItemDropperItem(value: 2, label: 'Two', isEnabled: false),
];

Widget _demo({
  required bool multi,
  TextStyle? fieldStyle,
  TextStyle? popupStyle,
  TextStyle? headerStyle,
  bool empty = false,
  bool highlighted = false,
}) => MaterialApp(
  theme: ThemeData(
    textTheme: const TextTheme(bodyLarge: TextStyle(fontSize: 22)),
  ),
  home: Scaffold(
    body: Center(
      child: multi
          ? MultiItemDropper<int>(
              items: empty ? const [] : _items,
              onChanged: (_) {},
              typingMode: ItemDropperTypingMode.typing,
              search: ItemDropperSearch<int>(highlightMatches: highlighted),
              sizing: ItemDropperSizing(width: 360, maxDropdownHeight: 400),
              style: ItemDropperStyle(
                fieldTextStyle: fieldStyle,
                popupTextStyle: popupStyle,
                popupGroupHeaderStyle: headerStyle,
              ),
            )
          : SingleItemDropper<int>(
              items: empty ? const [] : _items,
              onChanged: (_) {},
              typingMode: ItemDropperTypingMode.typing,
              search: ItemDropperSearch<int>(highlightMatches: highlighted),
              sizing: ItemDropperSizing(width: 360, maxDropdownHeight: 400),
              style: ItemDropperStyle(
                fieldTextStyle: fieldStyle,
                popupTextStyle: popupStyle,
                popupGroupHeaderStyle: headerStyle,
              ),
            ),
    ),
  ),
);

void main() {
  for (final multi in [false, true]) {
    for (final size in [null, 10.0, 24.0]) {
      testWidgets('popup and headers match field font: multi=$multi size=$size', (
        tester,
      ) async {
        await tester.pumpWidget(
          _demo(
            multi: multi,
            fieldStyle: size == null ? null : TextStyle(fontSize: size),
            popupStyle: const TextStyle(color: Colors.purple),
          ),
        );
        await tester.tap(find.byIcon(Icons.arrow_drop_down));
        await tester.pumpAndSettle();
        final fieldSize = tester
            .widget<EditableText>(find.byType(EditableText))
            .style
            .fontSize;
        expect(fieldSize, size ?? 14);
        for (final label in ['Numbers', 'One', 'Two']) {
          expect(
            tester.widget<Text>(find.text(label)).style!.fontSize,
            fieldSize,
            reason:
                '$label must use the field font size when no popup size is specified.',
          );
        }
        expect(
          tester.widget<Text>(find.text('One')).style!.color,
          Colors.purple,
        );
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets(
      'partial field style keeps default size in popup: multi=$multi',
      (tester) async {
        await tester.pumpWidget(
          _demo(
            multi: multi,
            fieldStyle: const TextStyle(color: Colors.red),
          ),
        );
        await tester.tap(find.byIcon(Icons.arrow_drop_down));
        await tester.pumpAndSettle();
        expect(
          tester.widget<EditableText>(find.byType(EditableText)).style.fontSize,
          14,
        );
        expect(tester.widget<Text>(find.text('One')).style!.fontSize, 14);
        // Field color must not override the selected/disabled popup colors.
        expect(
          tester.widget<Text>(find.text('One')).style!.color,
          isNot(Colors.red),
        );
      },
    );
    testWidgets('explicit popup and header sizes win: multi=$multi', (
      tester,
    ) async {
      await tester.pumpWidget(
        _demo(
          multi: multi,
          fieldStyle: const TextStyle(fontSize: 24),
          popupStyle: const TextStyle(fontSize: 12),
          headerStyle: const TextStyle(fontSize: 18),
        ),
      );
      await tester.tap(find.byIcon(Icons.arrow_drop_down));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('One')).style!.fontSize, 12);
      expect(tester.widget<Text>(find.text('Numbers')).style!.fontSize, 18);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).style.fontSize,
        24,
      );
    });
    testWidgets('no-results message matches field font: multi=$multi', (
      tester,
    ) async {
      await tester.pumpWidget(
        _demo(
          multi: multi,
          empty: true,
          fieldStyle: const TextStyle(fontSize: 24),
        ),
      );
      await tester.tap(find.byIcon(Icons.arrow_drop_down));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.text('No results found')).style!.fontSize,
        24,
      );
    });
    testWidgets(
      'open highlighted popup follows field font changes: multi=$multi',
      (tester) async {
        await tester.pumpWidget(
          _demo(
            multi: multi,
            highlighted: true,
            fieldStyle: const TextStyle(fontSize: 24),
          ),
        );
        await tester.enterText(find.byType(TextField), 'On');
        await tester.pumpAndSettle();
        Text label() => tester.widget<Text>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Text && widget.textSpan?.toPlainText() == 'One',
          ),
        );
        expect(label().textSpan, isNotNull);
        expect(label().style!.fontSize, 24);
        await tester.pumpWidget(
          _demo(
            multi: multi,
            highlighted: true,
            fieldStyle: const TextStyle(fontSize: 18),
          ),
        );
        await tester.pumpAndSettle();
        expect(label().style!.fontSize, 18);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
