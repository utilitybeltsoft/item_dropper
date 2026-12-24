import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const customDecoration = BoxDecoration(color: Colors.orange);

void main() {
  const items = [ItemDropperItem(value: 'apple', label: 'Apple')];

  for (final multi in [false, true]) {
    testWidgets(
      'custom field decoration survives focus changes: multi=$multi',
      (tester) async {
        final fieldKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: multi
                  ? MultiItemDropper<String>(
                      key: fieldKey,
                      items: items,
                      onChanged: (_) {},
                      sizing: ItemDropperSizing(width: 300),
                      style: ItemDropperStyle(
                        fieldDecoration: customDecoration,
                      ),
                    )
                  : SingleItemDropper<String>(
                      key: fieldKey,
                      items: items,
                      onChanged: (_) {},
                      sizing: ItemDropperSizing(width: 300),
                      style: ItemDropperStyle(
                        fieldDecoration: customDecoration,
                      ),
                    ),
            ),
          ),
        );
        final customField = find.descendant(
          of: find.byKey(fieldKey),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                identical(widget.decoration, customDecoration),
          ),
        );
        expect(customField, findsOneWidget);
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(customField, findsOneWidget);
      },
    );

    testWidgets('default field border follows focus changes: multi=$multi', (
      tester,
    ) async {
      final fieldKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: multi
                ? MultiItemDropper<String>(
                    key: fieldKey,
                    items: items,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 300),
                  )
                : SingleItemDropper<String>(
                    key: fieldKey,
                    items: items,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 300),
                  ),
          ),
        ),
      );
      final decoratedField = find.descendant(
        of: find.byKey(fieldKey),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).gradient != null,
        ),
      );
      Color borderColor() {
        final decoration =
            tester.widget<Container>(decoratedField).decoration!
                as BoxDecoration;
        return (decoration.border! as Border).top.color;
      }

      final scheme = Theme.of(tester.element(find.byType(TextField)))
          .colorScheme;
      expect(borderColor(), scheme.outline);
      final input = tester.widget<TextField>(find.byType(TextField));
      // Repeat without reconstructing the dropdown, exercising both transitions.
      for (var cycle = 0; cycle < 2; cycle++) {
        input.focusNode!.requestFocus();
        await tester.pumpAndSettle();
        expect(borderColor(), scheme.primary);
        input.focusNode!.unfocus();
        await tester.pumpAndSettle();
        expect(borderColor(), scheme.outline);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
