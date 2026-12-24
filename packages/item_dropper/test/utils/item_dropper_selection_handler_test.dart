import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_selection_handler.dart';

void main() {
  const choice = ItemDropperItem<int>(value: 42, label: 'Pear');
  const action = ItemDropperAddAction(
    searchText: 'Pear',
    label: 'Create [Pear]',
  );

  test('ordinary choices do not dispatch creation', () {
    final handled = ItemDropperSelectionHandler.handleAddItemIfNeeded<int>(
      item: choice,
      onAddItem: (_) => throw StateError('not an add action'),
      onItemCreated: (_) => throw StateError('not a new choice'),
    );
    expect(handled, isFalse);
  });

  test('cancelled add actions are still handled and never select a choice', () {
    final queries = <String>[];
    final handled = ItemDropperSelectionHandler.handleAddItemIfNeeded<int>(
      item: action,
      onAddItem: (query) {
        queries.add(query);
        return null;
      },
      onItemCreated: (_) => throw StateError('creation was cancelled'),
    );
    expect(handled, isTrue);
    expect(queries, ['Pear']);
  });

  test('an add action with no creation callback cannot fall through', () {
    final handled = ItemDropperSelectionHandler.handleAddItemIfNeeded<int>(
      item: action,
      onAddItem: null,
      onItemCreated: (_) => throw StateError('no creation callback'),
    );
    expect(handled, isTrue);
  });

  test(
    'accepted choices are delivered once using the original action query',
    () {
      final created = <ItemDropperItem<int>>[];
      final queries = <String>[];
      final handled = ItemDropperSelectionHandler.handleAddItemIfNeeded<int>(
        item: action,
        onAddItem: (query) {
          queries.add(query);
          return choice;
        },
        onItemCreated: created.add,
      );
      expect(handled, isTrue);
      expect(queries, ['Pear']);
      expect(created, [same(choice)]);
    },
  );
}
