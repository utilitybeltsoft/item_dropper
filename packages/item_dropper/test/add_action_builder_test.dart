import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const apple = ItemDropperItem<int>(value: 1, label: 'Apple');
const created = ItemDropperItem<int>(value: 2, label: 'App');

class _ActionLocalizations extends ItemDropperLocalizations {
  const _ActionLocalizations();

  @override
  String formatAddItemLabel(String text) => 'Create [$text]';
}

void main() {
  for (final multi in [false, true]) {
    for (final customAction in [false, true]) {
      for (final empty in [false, true]) {
        testWidgets(
          'item builders can read values while adding: multi=$multi custom=$customAction empty=$empty',
          (tester) async {
            final actions = <ItemDropperAddAction>[];
            final values = <int>[];
            final queries = <String>[];
            final selections = <List<ItemDropperItem<int>>>[];
            Widget itemBuilder(
              BuildContext context,
              ItemDropperItem<int> item,
              bool selected,
            ) {
              // No sentinel check: every item delivered here must have a value.
              values.add(item.value);
              return Text('Item ${item.value}: ${item.label}');
            }

            Widget actionBuilder(
              BuildContext context,
              ItemDropperAddAction action,
            ) {
              actions.add(action);
              return Text('Create ${action.searchText}');
            }

            ItemDropperItem<int> add(String query) {
              queries.add(query);
              return created;
            }

            final items = empty ? <ItemDropperItem<int>>[] : [apple];
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: multi
                      ? MultiItemDropper<int>(
                          items: items,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: selections.add,
                          onAddItem: add,
                          localizations: const _ActionLocalizations(),
                          popupItemBuilder: itemBuilder,
                          popupAddItemBuilder: customAction
                              ? actionBuilder
                              : null,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<int>(
                          items: items,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: (item) => selections.add([?item]),
                          onAddItem: add,
                          localizations: const _ActionLocalizations(),
                          popupItemBuilder: itemBuilder,
                          popupAddItemBuilder: customAction
                              ? actionBuilder
                              : null,
                          sizing: ItemDropperSizing(width: 300),
                        ),
                ),
              ),
            );
            await tester.tap(find.byType(TextField));
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextField), 'App');
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            if (!empty) {
              expect(values, isNotEmpty);
              expect(values.toSet(), {1});
              expect(find.text('Item 1: Apple'), findsOneWidget);
            } else {
              expect(values, isEmpty);
            }
            final label = customAction ? 'Create App' : 'Create [App]';
            expect(find.text(label), findsOneWidget);
            if (customAction) {
              expect(actions, isNotEmpty);
              expect(actions.last.searchText, 'App');
              expect(actions.last.label, 'Create [App]');
            }
            if (empty) {
              await tester.testTextInput.receiveAction(TextInputAction.done);
            } else {
              await tester.tap(find.text(label));
            }
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(queries, ['App']);
            expect(selections, [
              [created],
            ]);
          },
        );
      }
    }
  }
}
