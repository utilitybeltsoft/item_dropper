import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_items_utils.dart';
import 'package:item_dropper/src/utils/item_dropper_add_item_utils.dart';

void main() {
  group('ItemDropperItemsUtils', () {
    ItemDropperItem<String> item(String value) {
      return ItemDropperItem<String>(value: value, label: value);
    }

    group('findItemIndex', () {
      test('finds a reconstructed add action without reading its value', () {
        final action = ItemDropperAddItemUtils.createAddItem<String>('A', []);
        final reconstructed = ItemDropperAddItemUtils.createAddItem<String>(
          'A',
          [],
        );
        expect(
          ItemDropperItemsUtils.findItemIndex<String>([
            item('A'),
            action,
          ], reconstructed),
          1,
        );
        expect(
          ItemDropperItemsUtils.findItemIndex<String>([action], item('A')),
          -1,
        );
      });

      test('preserves the position of an identical duplicate', () {
        final first = item('A');
        final second = item('A');

        expect(
          ItemDropperItemsUtils.findItemIndex<String>([first, second], second),
          1,
        );
      });

      test('finds a reconstructed item by value and role', () {
        final original = ItemDropperItem<String>(
          value: 'A',
          label: 'Original label',
        );
        final reconstructed = ItemDropperItem<String>(
          value: 'A',
          label: 'Mapped label',
        );

        expect(
          ItemDropperItemsUtils.findItemIndex<String>([
            original,
          ], reconstructed),
          0,
        );
      });

      test('does not confuse an add sentinel with a normal item', () {
        final normal = item('A');
        final addItem = ItemDropperAddAction(searchText: 'A', label: 'Add "A"');
        final reconstructedAddItem = ItemDropperAddAction(
          searchText: 'A',
          label: 'Create A',
        );

        expect(
          ItemDropperItemsUtils.findItemIndex<String>([
            normal,
            addItem,
          ], reconstructedAddItem),
          1,
        );
      });

      test('does not confuse a group header with a normal item', () {
        final normal = item('A');
        final header = ItemDropperGroupHeader(label: 'Group A');
        final reconstructedHeader = ItemDropperGroupHeader(label: 'Group A');

        expect(
          ItemDropperItemsUtils.findItemIndex<String>([
            normal,
            header,
          ], reconstructedHeader),
          1,
        );
      });

      test('returns minus one when no value-and-role match exists', () {
        expect(
          ItemDropperItemsUtils.findItemIndex<String>([item('A')], item('B')),
          -1,
        );
      });
    });
  });
}
