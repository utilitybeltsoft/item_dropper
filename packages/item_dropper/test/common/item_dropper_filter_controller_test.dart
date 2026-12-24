import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_filter_controller.dart';

void main() {
  test('composed filtering caches by source identity and query', () {
    final controller = ItemDropperFilterController<String>();
    final items = [const ItemDropperItem(value: 'a', label: 'Apple')];
    List<ItemDropperRow<String>> filtered() => controller.filteredItems(
      items: items,
      searchText: 'ap',
      isUserEditing: true,
      hasOnAddItemCallback: true,
      localizations: ItemDropperLocalizations.english,
    );
    expect(filtered().map((item) => item.label), ['Add "ap"', 'Apple']);
    expect(identical(filtered(), filtered()), isTrue);
    final replacement = [const ItemDropperItem(value: 'b', label: 'Apricot')];
    final replaced = controller.filteredItems(
      items: replacement,
      searchText: 'ap',
      isUserEditing: true,
      hasOnAddItemCallback: true,
      localizations: ItemDropperLocalizations.english,
    );
    expect(replaced.map((item) => item.label), ['Add "ap"', 'Apricot']);
  });

  group('ItemDropperFilterController', () {
    late List<ItemDropperItem<String>> items;
    late ItemDropperFilterController<String> controller;

    setUp(() {
      items = [
        ItemDropperItem<String>(value: 'apple', label: 'Apple'),
        ItemDropperItem<String>(value: 'banana', label: 'Banana'),
        ItemDropperItem<String>(value: 'apricot', label: 'Apricot'),
      ];
      controller = ItemDropperFilterController<String>();
    });

    test('browsing and editing the same text use distinct results', () {
      controller.configureSearch(
        ItemDropperSearch(compare: (a, b, _) => a.label.compareTo(b.label)),
      );
      List<ItemDropperRow<String>> filtered(bool editing) =>
          controller.filteredItems(
            items: items,
            searchText: 'ap',
            isUserEditing: editing,
            hasOnAddItemCallback: true,
            localizations: ItemDropperLocalizations.english,
          );

      final browsing = filtered(false);
      expect(browsing.map((row) => row.label), ['Apple', 'Apricot', 'Banana']);
      expect(filtered(false), same(browsing));
      final editing = filtered(true);
      expect(editing.map((row) => row.label), ['Add "ap"', 'Apple', 'Apricot']);
      expect(filtered(true), same(editing));
      expect(filtered(false), browsing);
    });

    test('uses diacritic folding for exact add-item checks', () {
      controller.configureSearch(
        const ItemDropperSearch<String>(foldDiacritics: true),
      );
      const cafe = ItemDropperItem<String>(value: 'cafe', label: 'Café');

      final filtered = controller.filteredItems(
        items: const [cafe],
        searchText: 'cafe',
        isUserEditing: true,
        hasOnAddItemCallback: true,
        localizations: ItemDropperLocalizations.english,
      );

      expect(filtered, [cafe]);
    });

    test('filters by search text and excludes selected values', () {
      final filtered = controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        excludeValues: {'apple'},
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );

      expect(filtered.map((item) => item.label), ['Apricot']);
    });

    test(
      'adds add-item row when callback exists and no exact match exists',
      () {
        final filtered = controller.filteredItems(
          items: items,
          searchText: 'Orange',
          isUserEditing: true,
          hasOnAddItemCallback: true,
          localizations: ItemDropperLocalizations.english,
        );

        expect(filtered.first.label, 'Add "Orange"');
        expect(filtered.first, isA<ItemDropperAddAction>());
      },
    );

    test('does not add add-item row for exact match', () {
      final filtered = controller.filteredItems(
        items: items,
        searchText: 'Apple',
        isUserEditing: true,
        hasOnAddItemCallback: true,
        localizations: ItemDropperLocalizations.english,
      );

      expect(filtered.map((item) => item.label), ['Apple']);
    });

    test('a selected exact match still prevents a duplicate add row', () {
      List<ItemDropperRow<String>> filtered(String selected, int version) =>
          controller.filteredItems(
            items: items,
            searchText: 'Apple',
            isUserEditing: true,
            excludeValues: {selected},
            selectionVersion: version,
            hasOnAddItemCallback: true,
            localizations: ItemDropperLocalizations.english,
          );

      expect(filtered('apple', 1), isEmpty);
      expect(filtered('banana', 2), [items.first]);
    });

    test('reuses results for unchanged inputs', () {
      List<ItemDropperRow<String>> filtered() => controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        excludeValues: const {},
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );

      final first = filtered();
      expect(filtered(), same(first));
    });

    test('uses current selected values when count is unchanged', () {
      final first = controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        excludeValues: {'apple'},
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );
      final second = controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        excludeValues: {'apricot'},
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );

      expect(
        first.whereType<ItemDropperItem<String>>().map((item) => item.value),
        ['apricot'],
      );
      expect(
        second.whereType<ItemDropperItem<String>>().map((item) => item.value),
        ['apple'],
      );
    });

    test('reads in-place changes to selected values', () {
      final selectedValues = {'apple'};
      controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        excludeValues: selectedValues,
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );

      selectedValues
        ..clear()
        ..add('apricot');
      final filtered = controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        excludeValues: selectedValues,
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );

      expect(
        filtered.whereType<ItemDropperItem<String>>().map((item) => item.value),
        ['apple'],
      );
    });

    test('uses current add-item callback availability', () {
      final withoutAddItem = controller.filteredItems(
        items: items,
        searchText: 'Orange',
        isUserEditing: true,
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );
      final withAddItem = controller.filteredItems(
        items: items,
        searchText: 'Orange',
        isUserEditing: true,
        hasOnAddItemCallback: true,
        localizations: ItemDropperLocalizations.english,
      );

      expect(withoutAddItem, isEmpty);
      expect(withAddItem.single, isA<ItemDropperAddAction>());
    });

    test('uses current localized add-item delimiters', () {
      final english = controller.filteredItems(
        items: items,
        searchText: 'Orange',
        isUserEditing: true,
        hasOnAddItemCallback: true,
        localizations: ItemDropperLocalizations.english,
      );
      const localized = ItemDropperLocalizations(
        addItemPrefix: 'Create [',
        addItemSuffix: ']',
      );
      final translated = controller.filteredItems(
        items: items,
        searchText: 'Orange',
        isUserEditing: true,
        hasOnAddItemCallback: true,
        localizations: localized,
      );

      expect(english.single.label, 'Add "Orange"');
      expect(translated.single.label, 'Create [Orange]');
    });

    test('reads replacement item lists', () {
      final first = controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );
      final replacementItems = [
        ItemDropperItem<String>(value: 'application', label: 'Application'),
      ];
      final second = controller.filteredItems(
        items: replacementItems,
        searchText: 'ap',
        isUserEditing: true,
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );

      expect(first.length, 2);
      expect(
        second.whereType<ItemDropperItem<String>>().single.value,
        'application',
      );
    });

    test('validates same-list edits only when the owner reports an update', () {
      final first = controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );
      items[0] = ItemDropperItem<String>(value: 'apple', label: 'Pear');
      items.add(ItemDropperItem<String>(value: 'apricot2', label: 'Apricot'));
      controller.validateItems(items);

      final second = controller.filteredItems(
        items: items,
        searchText: 'ap',
        isUserEditing: true,
        hasOnAddItemCallback: false,
        localizations: ItemDropperLocalizations.english,
      );

      expect(second, isNot(same(first)));
      expect(second.map((item) => item.label), ['Apricot', 'Apricot']);
    });
  });
}
