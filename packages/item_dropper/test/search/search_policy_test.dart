import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_filter_utils.dart';
import 'package:item_dropper/src/common/item_dropper_filter_controller.dart';

void main() {
  test(
    'custom matching receives case-preserved queries on every evaluation',
    () {
      var calls = 0;
      final filter = ItemDropperFilterUtils<String>();
      final items = const [
        ItemDropperItem(value: 'A', label: 'Upper'),
        ItemDropperItem(value: 'a', label: 'Lower'),
      ];
      filter.configureSearch(
        ItemDropperSearch(
          filter: (item, query) {
            calls++;
            return item.value == query;
          },
        ),
      );
      expect(filter.getFiltered(items, ' A ', isUserEditing: true), [
        items.first,
      ]);
      expect(filter.getFiltered(items, 'A', isUserEditing: true), [
        items.first,
      ]);
      expect(calls, 4);
      expect(filter.getFiltered(items, 'a', isUserEditing: true), [items.last]);
      expect(calls, 6);
      filter.configureSearch(ItemDropperSearch(filter: (item, query) => true));
      expect(filter.getFiltered(items, 'a', isUserEditing: true), items);
    },
  );

  test(
    'query-aware ranking is stable and leaves the original list unchanged',
    () {
      const a = ItemDropperItem(value: 1, label: 'xylophone');
      const b = ItemDropperItem(value: 2, label: 'box');
      const c = ItemDropperItem(value: 3, label: 'xenon');
      final items = [b, a, c];
      final filter = ItemDropperFilterUtils<int>()
        ..configureSearch(
          ItemDropperSearch(
            compare: (a, b, query) {
              return (b.label.startsWith(query) ? 1 : 0) -
                  (a.label.startsWith(query) ? 1 : 0);
            },
          ),
        );
      expect(filter.getFiltered(items, 'x', isUserEditing: true), [a, c, b]);
      expect(items, [b, a, c]);
    },
  );

  test('retained headers accompany matching groups, with ranking inside each group', () {
    const h1 = ItemDropperGroupHeader(label: 'First');
    const h2 = ItemDropperGroupHeader(label: 'Empty');
    const h3 = ItemDropperGroupHeader(label: 'Last');
    const a = ItemDropperItem(value: 'a', label: 'Match A');
    const b = ItemDropperItem(value: 'b', label: 'Match B');
    const c = ItemDropperItem(value: 'c', label: 'Match C');
    const other = ItemDropperItem(value: 'other', label: 'Other');
    final List<ItemDropperRow<String>> items = [h1, a, b, h2, other, h3, c];
    final filter = ItemDropperFilterUtils<String>()
      ..configureSearch(
        ItemDropperSearch(
          retainGroupHeaders: true,
          compare: (a, b, _) => b.label.compareTo(a.label),
        ),
      );
    expect(filter.getFiltered(items, 'match', isUserEditing: true), [
      h1,
      b,
      a,
      h3,
      c,
    ]);
    expect(
      filter.getFiltered(
        items,
        'match',
        isUserEditing: true,
        excludeValues: {'c', 'h1'},
      ),
      [h1, b, a],
    );
    // Browsing includes the nonmatching group again.
    expect(filter.getFiltered(items, '', isUserEditing: true), [
      h1,
      b,
      a,
      h2,
      other,
      h3,
      c,
    ]);
  });

  test(
    'remote rows are authoritative unless an explicit predicate is supplied',
    () {
      const result = ItemDropperItem(value: 1, label: 'Server supplied');
      final items = [result];
      final filter = ItemDropperFilterUtils<int>()
        ..configureSearch(ItemDropperSearch(load: (_) async => items));
      expect(
        filter.getFiltered(items, 'unrelated query', isUserEditing: true),
        items,
      );
      filter.configureSearch(
        ItemDropperSearch(load: (_) async => items, filter: (_, _) => false),
      );
      expect(
        filter.getFiltered(items, 'unrelated query', isUserEditing: true),
        isEmpty,
      );
    },
  );

  test(
    'composed multi-select filtering applies current policies and selections',
    () {
      const header = ItemDropperGroupHeader(label: 'Group');
      const a = ItemDropperItem(value: 'a', label: 'Alpha');
      const b = ItemDropperItem(value: 'b', label: 'Beta');
      final List<ItemDropperRow<String>> items = [header, a, b];
      final controller = ItemDropperFilterController<String>();
      controller.configureSearch(
        ItemDropperSearch(filter: (_, _) => true, retainGroupHeaders: true),
      );
      List<ItemDropperRow<String>> filtered(Set<String> selected) =>
          controller.filteredItems(
            items: items,
            searchText: 'query',
            isUserEditing: true,
            excludeValues: selected,
            hasOnAddItemCallback: false,
            localizations: ItemDropperLocalizations.english,
          );
      expect(filtered({'a'}), [header, b]);
      expect(filtered({'b'}), [header, a]);
      controller.configureSearch(
        ItemDropperSearch(filter: (_, _) => false, retainGroupHeaders: true),
      );
      expect(filtered({}), isEmpty);
    },
  );
}
