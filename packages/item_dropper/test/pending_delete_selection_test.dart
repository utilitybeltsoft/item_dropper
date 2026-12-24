import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

import 'support/material_tooltip_finder.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple', isDeletable: true);
const _banana = ItemDropperItem(value: 'b', label: 'Banana');

void main() {
  for (final multi in [false, true]) {
    for (final confirm in [false, true]) {
      testWidgets(
        'pending delete notifies selection changes: multi=$multi confirm=$confirm',
        (tester) async {
          var items = [_apple, _banana];
          var selected = <ItemDropperItem<String>>[];
          final events = <String>[];
          late StateSetter rebuild;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (_, setState) {
                    rebuild = setState;
                    void change(List<ItemDropperItem<String>> value) {
                      events.add(
                        'selection:${value.map((item) => item.value).join(',')}',
                      );
                      setState(() => selected = List.of(value));
                    }

                    void delete(ItemDropperItem<String> item) {
                      events.add('delete:${item.value}');
                      setState(
                        () => items = items
                            .where((entry) => entry != item)
                            .toList(),
                      );
                    }

                    return multi
                        ? MultiItemDropper<String>(
                            items: items,
                            selectedItems: selected,
                            isSelectionControlled: true,
                            onChanged: change,
                            onDeleteItem: delete,
                            sizing: ItemDropperSizing(width: 300),
                          )
                        : SingleItemDropper<String>(
                            items: items,
                            selectedItem: selected.firstOrNull,
                            isSelectionControlled: true,
                            onChanged: (item) =>
                                change(item == null ? [] : [item]),
                            onDeleteItem: delete,
                            sizing: ItemDropperSizing(width: 300),
                          );
                  },
                ),
              ),
            ),
          );
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          await tester.longPress(find.text('Apple').last);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          // A parent can select the pending target while confirmation is open.
          rebuild(() => selected = multi ? [_apple, _banana] : [_apple]);
          await tester.pumpAndSettle();
          await tester.tap(find.text(confirm ? 'Delete' : 'Cancel'));
          await tester.pumpAndSettle();
          expect(
            events,
            confirm
                ? [multi ? 'selection:b' : 'selection:', 'delete:a']
                : isEmpty,
          );
          expect(
            selected,
            confirm
                ? (multi ? [_banana] : [])
                : (multi ? [_apple, _banana] : [_apple]),
          );
          // An unrelated rebuild must not resurrect the deleted selection.
          rebuild(() {});
          await tester.pumpAndSettle();
          expect(selected.any((item) => item.value == 'a'), !confirm);
          if (multi && confirm) {
            expect(byMaterialTooltip('Remove Apple'), findsNothing);
            expect(byMaterialTooltip('Remove Banana'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
