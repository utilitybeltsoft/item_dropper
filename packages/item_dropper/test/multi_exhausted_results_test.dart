import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
];

void main() {
  for (final remote in [false, true]) {
    for (final keyboard in [false, true]) {
      testWidgets(
        'multi keeps exhausted results visible: remote=$remote keyboard=$keyboard',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          var selected = <ItemDropperItem<String>>[];
          final search = remote
              ? ItemDropperSearch<String>(
                  debounce: Duration.zero,
                  load: (_) async => _items,
                )
              : null;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (_, setState) => MultiItemDropper<String>(
                    items: remote ? [] : _items,
                    selectedItems: selected,
                    controller: controller,
                    typingMode: ItemDropperTypingMode.typing,
                    search: search,
                    onChanged: (items) =>
                        setState(() => selected = List.of(items)),
                    sizing: ItemDropperSizing(width: 300),
                  ),
                ),
              ),
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          for (var i = 0; i < _items.length; i++) {
            if (keyboard) {
              await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
              await tester.pumpAndSettle();
              tester.widget<TextField>(find.byType(TextField)).onSubmitted!('');
            } else {
              await tester.tap(find.text(_items[i].label).last);
            }
            await tester.pumpAndSettle();
            expect(selected, hasLength(i + 1));
          }
          expect(find.byIcon(Icons.arrow_drop_up), findsOneWidget);
          expect(find.text('No results found'), findsOneWidget);
          controller.clear();
          await tester.pumpAndSettle();
          expect(selected, isEmpty);
          expect(find.text('No results found'), findsNothing);
          expect(find.text('Apple'), findsOneWidget);
          expect(find.text('Banana'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
