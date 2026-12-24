import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

class _Record {
  const _Record();
}

void main() {
  for (final multi in [false, true]) {
    for (final cancel in [false, true]) {
      for (final persist in [false, true]) {
        testWidgets(
          'create first item: multi=$multi, cancel=$cancel, persist=$persist',
          (tester) async {
            final items = persist
                ? <ItemDropperItem<_Record>>[]
                : const <ItemDropperItem<_Record>>[];
            final requests = <String>[];
            final changes = <List<ItemDropperItem<_Record>>>[];
            final created = ItemDropperItem<_Record>(
              value: const _Record(),
              label: 'Apple',
            );
            ItemDropperItem<_Record>? add(String text) {
              requests.add(text);
              if (cancel) return null;
              if (persist) items.add(created);
              return created;
            }

            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: multi
                      ? MultiItemDropper<_Record>(
                          typingMode: ItemDropperTypingMode.typing,
                          items: items,
                          onChanged: changes.add,
                          onAddItem: add,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<_Record>(
                          items: items,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: (item) => changes.add([?item]),
                          onAddItem: add,
                          sizing: ItemDropperSizing(width: 300),
                        ),
                ),
              ),
            );
            final field = find.byType(TextField);
            await tester.tap(field);
            await tester.pumpAndSettle();
            for (final text in ['A', 'Apple']) {
              await tester.enterText(field, text);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              expect(find.text('Add "$text"'), findsOneWidget);
              expect(requests, isEmpty);
              expect(changes, isEmpty);
            }
            await tester.tap(find.text('Add "Apple"'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(requests, ['Apple']);
            expect(items, !cancel && persist ? [created] : isEmpty);
            expect(
              changes,
              cancel
                  ? isEmpty
                  : [
                      [created],
                    ],
            );
            if (!cancel) {
              expect(find.text('Apple'), findsWidgets);
              expect(changes.single.single.value, same(created.value));
            }
          },
        );
      }
    }
  }
}
