import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

import 'support/material_tooltip_finder.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple');
const _banana = ItemDropperItem(value: 'b', label: 'Banana');

void main() {
  testWidgets(
    'clear requested inside onChanged waits for that callback to return',
    (tester) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      final callbackValues = <List<ItemDropperItem<String>>>[];
      final events = <String>[];
      var requested = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiItemDropper<String>(
              items: const [_apple, _banana],
              typingMode: ItemDropperTypingMode.browse,
              controller: controller,
              onChanged: (items) {
                callbackValues.add(List.of(items));
                events.add('changed:${items.map((e) => e.value).join(',')}');
                if (!requested) {
                  requested = true;
                  controller.clear();
                  events.add('clear returned');
                }
              },
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();
      expect(callbackValues, [
        [_apple],
        <ItemDropperItem<String>>[],
      ]);
      expect(events, ['changed:a', 'clear returned', 'changed:']);
      expect(byMaterialTooltip('Remove Apple'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
