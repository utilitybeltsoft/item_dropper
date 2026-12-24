import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_deletion_handler.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple', isDeletable: true);
const _banana = ItemDropperItem(value: 'b', label: 'Banana');

void main() {
  for (final multi in [false, true]) {
    for (final rebuildParent in [false, true]) {
      for (final change in [
        'removed',
        'renamed',
        'disabled',
        'protected',
        'equivalent',
        'reordered',
      ]) {
        testWidgets(
          'pending target $change: multi=$multi rebuild=$rebuildParent',
          (tester) async {
            var items = [_apple, _banana];
            late StateSetter rebuild;
            final deleted = <ItemDropperItem<String>>[];
            var selectionChanges = 0;
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: StatefulBuilder(
                    builder: (context, setState) {
                      rebuild = setState;
                      return multi
                          ? MultiItemDropper<String>(
                              items: items,
                              selectedItems: [_banana],
                              onChanged: (_) => selectionChanges++,
                              onDeleteItem: deleted.add,
                              sizing: ItemDropperSizing(width: 300),
                            )
                          : SingleItemDropper<String>(
                              items: items,
                              selectedItem: _banana,
                              onChanged: (_) => selectionChanges++,
                              onDeleteItem: deleted.add,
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
            final incoming = switch (change) {
              'removed' => [_banana],
              'renamed' => [
                const ItemDropperItem(
                  value: 'a',
                  label: 'Green Apple',
                  isDeletable: true,
                ),
                _banana,
              ],
              'disabled' => [
                const ItemDropperItem(
                  value: 'a',
                  label: 'Apple',
                  isDeletable: true,
                  isEnabled: false,
                ),
                _banana,
              ],
              'protected' => [
                const ItemDropperItem(value: 'a', label: 'Apple'),
                _banana,
              ],
              'equivalent' => [
                ItemDropperItem(value: 'a', label: 'Apple', isDeletable: true),
                _banana,
              ],
              _ => [_banana, _apple],
            };
            if (change == 'equivalent') {
              expect(identical(incoming.first, _apple), isFalse);
            }
            if (rebuildParent) {
              rebuild(() => items = incoming);
              await tester.pumpAndSettle();
            } else {
              items
                ..clear()
                ..addAll(incoming);
            }
            await tester.tap(find.text('Delete'));
            await tester.pumpAndSettle();
            expect(
              deleted,
              ['equivalent', 'reordered'].contains(change) ? [_apple] : isEmpty,
            );
            expect(selectionChanges, 0);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'missing pending target does not clear a parent-selected value: multi=$multi',
      (tester) async {
        var items = [_apple, _banana];
        var selection = [_banana];
        late StateSetter rebuild;
        var selectionChanges = 0;
        final deleted = <ItemDropperItem<String>>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return multi
                      ? MultiItemDropper<String>(
                          items: items,
                          selectedItems: selection,
                          onChanged: (_) => selectionChanges++,
                          onDeleteItem: deleted.add,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: items,
                          selectedItem: selection.single,
                          onChanged: (_) => selectionChanges++,
                          onDeleteItem: deleted.add,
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
        rebuild(() {
          items = [_banana];
          selection = [_apple];
        });
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(deleted, isEmpty);
        expect(selectionChanges, 0);
        expect(selection, [_apple]);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'changing the remote policy invalidates a pending target: multi=$multi',
      (tester) async {
        var search = ItemDropperSearch<String>(
          load: (_) async => [_apple, _banana],
        );
        late StateSetter rebuild;
        final deleted = <ItemDropperItem<String>>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return multi
                      ? MultiItemDropper<String>(
                          items: const [],
                          search: search,
                          onChanged: (_) {},
                          onDeleteItem: deleted.add,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: const [],
                          search: search,
                          onChanged: (_) {},
                          onDeleteItem: deleted.add,
                          sizing: ItemDropperSizing(width: 300),
                        );
                },
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Apple'));
        await tester.pumpAndSettle();
        rebuild(() => search = ItemDropperSearch(load: (_) async => [_banana]));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(deleted, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final removeDuringSelection in [false, true]) {
    testWidgets(
      'rechecks target before deletion but still refreshes successful removals: selection=$removeDuringSelection',
      (tester) async {
        final items = [_apple];
        var deletes = 0;
        var refreshes = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => ItemDropperDeletionHandler.confirmAndDelete(
                    context: context,
                    item: _apple,
                    localizations: ItemDropperLocalizations.english,
                    canDelete: () => true,
                    isItemCurrent: () => items.contains(_apple),
                    removeFromSelection: () {
                      if (removeDuringSelection) items.clear();
                    },
                    onDeleteItem: (_) {
                      deletes++;
                      items.clear();
                    },
                    refreshItems: () => refreshes++,
                  ),
                  child: const Text('Request deletion'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Request deletion'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(deletes, removeDuringSelection ? 0 : 1);
        expect(refreshes, removeDuringSelection ? 0 : 1);
        expect(items, isEmpty);
      },
    );
  }
}
