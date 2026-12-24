import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_filter_utils.dart';
import 'package:item_dropper/src/utils/item_dropper_items_utils.dart';

const apple = ItemDropperItem<int>(value: 1, label: 'Apple');
const banana = ItemDropperItem<int>(value: 2, label: 'Banana');
const rows = <ItemDropperRow<int>>[
  ItemDropperGroupHeader(label: 'Fruit'),
  apple,
  banana,
];

void main() {
  test('header equality and lookup need no choice value', () {
    final first = ItemDropperGroupHeader(label: 'Fruit');
    final second = ItemDropperGroupHeader(label: 'Fruit');
    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect({first, second}, hasLength(1));
    expect(first, isNot(isA<ItemDropperItem<int>>()));
    expect(
      ItemDropperItemsUtils.findItemIndex<int>([first, second], second),
      1,
    );
    expect(ItemDropperItemsUtils.findItemIndex<int>(rows, second), 0);
  });

  test('filter callbacks and exclusions only read choice values', () {
    final values = <int>[];
    final filter = ItemDropperFilterUtils<int>()
      ..configureSearch(
        ItemDropperSearch(
          filter: (item, query) {
            values.add(item.value);
            return item.label.toLowerCase().contains(query.toLowerCase());
          },
        ),
      );
    expect(
      filter.getFiltered(rows, 'ban', isUserEditing: true, excludeValues: {1}),
      [rows.first, banana],
    );
    expect(values, [2]);
    expect(filter.getFiltered(rows, 'Fruit', isUserEditing: true), isEmpty);
  });

  for (final multi in [false, true]) {
    for (final remote in [false, true]) {
      for (final customHeader in [false, true]) {
        testWidgets(
          'value-free headers render but cannot be selected: multi=$multi remote=$remote custom=$customHeader',
          (tester) async {
            final selections = <List<ItemDropperItem<int>>>[];
            final values = <int>[];
            Widget choiceBuilder(
              BuildContext context,
              ItemDropperItem<int> item,
              bool selected,
            ) {
              values.add(item.value);
              return Text('Choice ${item.value}: ${item.label}');
            }

            Widget headerBuilder(
              BuildContext context,
              ItemDropperGroupHeader header,
            ) => Text('Group: ${header.label}');
            final search = remote
                ? ItemDropperSearch<int>(
                    load: (_) async => rows,
                    debounce: Duration.zero,
                  )
                : null;
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: multi
                      ? MultiItemDropper<int>(
                          items: remote ? const [] : rows,
                          search: search,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: selections.add,
                          popupItemBuilder: choiceBuilder,
                          popupGroupHeaderBuilder: customHeader
                              ? headerBuilder
                              : null,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<int>(
                          items: remote ? const [] : rows,
                          search: search,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: (item) => selections.add([?item]),
                          popupItemBuilder: choiceBuilder,
                          popupGroupHeaderBuilder: customHeader
                              ? headerBuilder
                              : null,
                          sizing: ItemDropperSizing(width: 300),
                        ),
                ),
              ),
            );
            await tester.tap(find.byType(TextField));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(values.toSet(), {1, 2});
            final label = customHeader ? 'Group: Fruit' : 'Fruit';
            expect(find.text(label), findsOneWidget);
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
            expect(selections, isEmpty);
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
            await tester.testTextInput.receiveAction(TextInputAction.done);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(selections, [
              [apple],
            ]);
          },
        );
      }
    }
  }
}
