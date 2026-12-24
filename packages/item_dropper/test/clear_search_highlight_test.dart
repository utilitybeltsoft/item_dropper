import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
  ItemDropperItem(value: 'c', label: 'Cherry'),
];

void main() {
  for (final multi in [false, true]) {
    for (final command in [false, true]) {
      for (final query in ['a', '']) {
        testWidgets(
          'clearing search forgets its highlight: multi=$multi controller=$command query=$query',
          (tester) async {
            final controller = ItemDropperController();
            addTearDown(controller.dispose);
            final changes = <List<ItemDropperItem<String>>>[];
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: multi
                      ? MultiItemDropper<String>(
                          items: _items,
                          typingMode: ItemDropperTypingMode.typing,
                          controller: controller,
                          onChanged: (items) => changes.add(List.of(items)),
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: _items,
                          typingMode: ItemDropperTypingMode.typing,
                          controller: controller,
                          onChanged: (item) =>
                              changes.add(item == null ? [] : [item]),
                          sizing: ItemDropperSizing(width: 300),
                        ),
                ),
              ),
            );
            controller.open();
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField), query);
            await tester.pumpAndSettle();
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
            await tester.pumpAndSettle();
            if (command) {
              controller.clear();
            } else {
              await tester.tap(find.byIcon(Icons.clear));
            }
            await tester.pumpAndSettle();
            expect(
              tester.widget<TextField>(find.byType(TextField)).controller!.text,
              '',
            );
            tester.widget<TextField>(find.byType(TextField)).onSubmitted!('');
            await tester.pumpAndSettle();
            expect(
              changes,
              isEmpty,
            ); // An ambiguous result set has no default choice.
            expect(find.byIcon(Icons.arrow_drop_up), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
