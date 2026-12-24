import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
];

Widget demo({
  required bool multi,
  bool enabled = true,
  bool selected = false,
  TextStyle? style,
  Widget Function(BuildContext, ItemDropperItem<String>, bool)? builder,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: multi
            ? MultiItemDropper<String>(
                items: items,
                enabled: enabled,
                selectedItems: selected ? [items.first] : null,
                onChanged: (_) {},
                popupItemBuilder: builder,
                sizing: ItemDropperSizing(width: 300),
                style: ItemDropperStyle(fieldTextStyle: style),
              )
            : SingleItemDropper<String>(
                items: items,
                enabled: enabled,
                selectedItem: selected ? items.first : null,
                typingMode: ItemDropperTypingMode.typing,
                onChanged: (_) {},
                popupItemBuilder: builder,
                sizing: ItemDropperSizing(width: 300),
                style: ItemDropperStyle(fieldTextStyle: style),
              ),
      ),
    ),
  );
}

void main() {
  for (final multi in [false, true]) {
    final kind = multi ? 'multi' : 'single';
    for (final enabled in [false, true]) {
      testWidgets(
        '$kind preserves field typography and colors (enabled=$enabled)',
        (tester) async {
          await tester.pumpWidget(
            demo(
              multi: multi,
              enabled: enabled,
              selected: true,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.purple,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          );
          final inputStyle = tester
              .widget<TextField>(find.byType(TextField))
              .style!;
          expect(inputStyle.fontSize, 18);
          expect(inputStyle.fontWeight, FontWeight.bold);
          expect(inputStyle.letterSpacing, 2);
          expect(inputStyle.color, Colors.purple);
          if (multi) {
            final chipStyle = tester.widget<Text>(find.text('Apple')).style!;
            expect(chipStyle.fontSize, 18);
            expect(chipStyle.fontWeight, FontWeight.bold);
            expect(chipStyle.letterSpacing, 2);
            expect(chipStyle.color, Colors.purple);
          }
          // A partial custom style keeps the default size unless it sets one.
          await tester.pumpWidget(
            demo(
              multi: multi,
              enabled: enabled,
              selected: true,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          );
          final partial = tester
              .widget<TextField>(find.byType(TextField))
              .style!;
          expect(partial.fontSize, 14);
          expect(partial.fontWeight, FontWeight.bold);
          expect(
            partial.color,
            enabled
                ? Theme.of(tester.element(find.byType(TextField)))
                      .colorScheme
                      .onSurface
                : Theme.of(tester.element(find.byType(TextField)))
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.38),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    for (final key in [LogicalKeyboardKey.space, LogicalKeyboardKey.enter]) {
      testWidgets(
        '$kind delegates ${key.keyLabel} to typing away from the start',
        (tester) async {
          await tester.pumpWidget(demo(multi: multi));
          final field = tester.widget<TextField>(find.byType(TextField));
          final node = field.focusNode!;
          final event = KeyDownEvent(
            physicalKey: key == LogicalKeyboardKey.space
                ? PhysicalKeyboardKey.space
                : PhysicalKeyboardKey.enter,
            logicalKey: key,
            timeStamp: Duration.zero,
          );
          field.controller!.value = const TextEditingValue(
            text: 'Apple',
            selection: TextSelection.collapsed(offset: 3),
          );
          expect(node.onKeyEvent!(node, event), KeyEventResult.ignored);
          await tester.pumpAndSettle();
          final popup = find.byWidgetPredicate(
            (widget) => widget is Material && widget.elevation == 4,
          );
          expect(popup, findsNothing);
          field.controller!.selection = const TextSelection.collapsed(
            offset: 0,
          );
          expect(node.onKeyEvent!(node, event), KeyEventResult.handled);
          await tester.pumpAndSettle();
          expect(popup, findsOneWidget);
          expect(field.controller!.text, 'Apple');
          expect(node.onKeyEvent!(node, event), KeyEventResult.ignored);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('$kind honors a custom popup builder', (tester) async {
      final rendered = <String>[];
      await tester.pumpWidget(
        demo(
          multi: multi,
          builder: (context, item, selected) {
            rendered.add(item.value);
            return Text('Custom ${item.label}');
          },
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.text('Custom Apple'), findsOneWidget);
      expect(find.text('Custom Banana'), findsOneWidget);
      expect(rendered, containsAll(['a', 'b']));
      expect(tester.takeException(), isNull);
    });
  }
}
