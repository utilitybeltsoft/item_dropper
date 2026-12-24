import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const apple = ItemDropperItem(value: 'a', label: 'Apple', isDeletable: true);
const banana = ItemDropperItem(value: 'b', label: 'Banana');

void main() {
  for (final multi in [false, true]) {
    final kind = multi ? 'multi' : 'single';
    testWidgets('$kind delete gestures follow the current callback', (
      tester,
    ) async {
      Widget field(ValueChanged<ItemDropperItem<String>>? onDelete) =>
          MaterialApp(
            home: Scaffold(
              body: multi
                  ? MultiItemDropper<String>(
                      items: const [apple, banana],
                      onChanged: (_) {},
                      onDeleteItem: onDelete,
                    )
                  : SingleItemDropper<String>(
                      items: const [apple, banana],
                      onChanged: (_) {},
                      onDeleteItem: onDelete,
                    ),
            ),
          );

      void checkGestures(String label, {required bool enabled}) {
        final row = tester.widget<InkWell>(find.widgetWithText(InkWell, label));
        expect(row.onTap, isNotNull);
        expect(row.onLongPress, enabled ? isNotNull : isNull);
        expect(row.onSecondaryTap, enabled ? isNotNull : isNull);
      }

      await tester.pumpWidget(field(null));
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      checkGestures('Apple', enabled: false);
      await tester.pumpWidget(field((_) {}));
      await tester.pumpAndSettle();
      checkGestures('Apple', enabled: true);
      checkGestures('Banana', enabled: false);
      await tester.pumpWidget(field(null));
      await tester.pumpAndSettle();
      checkGestures('Apple', enabled: false);
    });

    for (final change in [
      'disposed',
      'disabled',
      'callback removed',
      'callback replaced',
    ]) {
      testWidgets(
        '$kind rechecks deletion eligibility after confirmation: $change',
        (tester) async {
          var visible = true;
          var enabled = true;
          var hasCallback = true;
          var replacedCallback = false;
          var items = [apple, banana];
          late StateSetter rebuild;
          final originalDeletes = <ItemDropperItem<String>>[];
          final replacementDeletes = <ItemDropperItem<String>>[];
          var selectionChanges = 0;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    rebuild = setState;
                    if (!visible) return const SizedBox.shrink();
                    final deletes = replacedCallback
                        ? replacementDeletes
                        : originalDeletes;
                    void onDelete(ItemDropperItem<String> item) {
                      deletes.add(item);
                      setState(
                        () => items = items
                            .where((entry) => entry.value != item.value)
                            .toList(),
                      );
                    }

                    return multi
                        ? MultiItemDropper<String>(
                            items: items,
                            selectedItems: const [banana],
                            enabled: enabled,
                            onChanged: (_) => selectionChanges++,
                            onDeleteItem: hasCallback ? onDelete : null,
                            sizing: ItemDropperSizing(width: 300),
                          )
                        : SingleItemDropper<String>(
                            items: items,
                            selectedItem: banana,
                            enabled: enabled,
                            onChanged: (_) => selectionChanges++,
                            onDeleteItem: hasCallback ? onDelete : null,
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
          rebuild(() {
            switch (change) {
              case 'disposed':
                visible = false;
              case 'disabled':
                enabled = false;
              case 'callback removed':
                hasCallback = false;
              case 'callback replaced':
                replacedCallback = true;
            }
          });
          await tester.pumpAndSettle();
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
          expect(originalDeletes, isEmpty);
          expect(
            replacementDeletes,
            change == 'callback replaced' ? [apple] : isEmpty,
          );
          expect(selectionChanges, 0);
          expect(
            items,
            change == 'callback replaced' ? [banana] : [apple, banana],
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    for (final response in ['confirm', 'cancel', 'dismiss']) {
      testWidgets('$kind uses localized confirmation and handles $response', (
        tester,
      ) async {
        const localizations = ItemDropperLocalizations(
          deleteDialogTitle: 'Remove {label}?',
          deleteDialogContent: 'Remove this entry permanently?',
          deleteDialogDelete: 'Proceed',
          deleteDialogCancel: 'Keep',
        );
        final deleted = <ItemDropperItem<String>>[];
        var items = [apple, banana];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  void onDelete(ItemDropperItem<String> item) {
                    deleted.add(item);
                    setState(
                      () => items = items
                          .where((entry) => entry.value != item.value)
                          .toList(),
                    );
                  }

                  return multi
                      ? MultiItemDropper<String>(
                          items: items,
                          onChanged: (_) {},
                          onDeleteItem: onDelete,
                          localizations: localizations,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: items,
                          onChanged: (_) {},
                          onDeleteItem: onDelete,
                          localizations: localizations,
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
        expect(find.text('Remove Apple?'), findsOneWidget);
        expect(find.text('Remove this entry permanently?'), findsOneWidget);
        expect(find.text('Proceed'), findsOneWidget);
        expect(find.text('Keep'), findsOneWidget);
        if (response == 'dismiss') {
          await tester.tapAt(const Offset(5, 5));
        } else {
          await tester.tap(
            find.text(response == 'confirm' ? 'Proceed' : 'Keep'),
          );
        }
        await tester.pumpAndSettle();
        expect(deleted, response == 'confirm' ? [apple] : isEmpty);
        expect(find.byType(AlertDialog), findsNothing);
        if (response == 'confirm') {
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(find.text('Apple'), findsNothing);
        } else {
          // A covering dialog only suspends the open popup.
          expect(find.text('Apple'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
