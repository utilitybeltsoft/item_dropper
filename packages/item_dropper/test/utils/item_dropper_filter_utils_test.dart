import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_filter_utils.dart';

void main() {
  for (final withPolicy in [false, true]) {
    test(
      'in-place item changes need no initialization or invalidation: policy=$withPolicy',
      () {
        final filter = ItemDropperFilterUtils<String>();
        if (withPolicy) filter.configureSearch(const ItemDropperSearch());
        final items = [
          const ItemDropperItem(value: 'a', label: 'Apple'),
          const ItemDropperItem(value: 'b', label: 'Apricot'),
        ];
        List<String> labels() => filter
            .getFiltered(items, 'ap', isUserEditing: true)
            .map((item) => item.label)
            .toList();
        expect(labels(), ['Apple', 'Apricot']);
        items[0] = const ItemDropperItem(value: 'a', label: 'Pear');
        expect(labels(), ['Apricot']);
        items.add(const ItemDropperItem(value: 'c', label: 'Application'));
        expect(labels(), ['Apricot', 'Application']);
        items.insert(0, items.removeLast());
        expect(labels(), ['Application', 'Apricot']);
        items.removeLast();
        expect(labels(), ['Application']);
      },
    );
  }

  group('ItemDropperFilterUtils', () {
    late ItemDropperFilterUtils<String> filterUtils;
    late List<ItemDropperRow<String>> testItems;

    setUp(() {
      filterUtils = ItemDropperFilterUtils<String>();
      testItems = <ItemDropperRow<String>>[
        ItemDropperItem<String>(value: '1', label: 'Apple'),
        ItemDropperItem<String>(value: '2', label: 'Banana'),
        ItemDropperItem<String>(value: '3', label: 'Cherry'),
        ItemDropperItem<String>(value: '4', label: 'Date'),
        ItemDropperGroupHeader(label: 'Fruits'),
        ItemDropperItem<String>(value: '5', label: 'Elderberry'),
      ];
    });

    group('Normalization', () {
      test('normalizes labels during filtering', () {
        final items = [
          ItemDropperItem<String>(value: '1', label: '  APPLE  '),
          ItemDropperItem<String>(value: '2', label: 'BaNaNa'),
        ];

        final filtered = filterUtils.getFiltered(
          items,
          'app',
          isUserEditing: true,
        );

        expect(filtered.length, equals(1));
        expect(
          filtered[0].label,
          equals('  APPLE  '),
        ); // Original label preserved
      });
    });

    group('getFiltered - Not Editing', () {
      test('returns all items when not editing', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          'app',
          isUserEditing: false,
        );

        expect(filtered.length, equals(testItems.length));
      });

      test('returns all items when search text is empty', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          '',
          isUserEditing: true,
        );

        expect(filtered.length, equals(testItems.length));
      });
    });

    group('getFiltered - Basic Filtering', () {
      test('filters items by search text', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          'app',
          isUserEditing: true,
        );

        expect(filtered.length, equals(1));
        expect(filtered[0].label, equals('Apple'));
      });

      test('filtering is case insensitive', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          'APP',
          isUserEditing: true,
        );

        expect(filtered.length, equals(1));
        expect(filtered[0].label, equals('Apple'));
      });

      test('filtering trims whitespace', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          '  app  ',
          isUserEditing: true,
        );

        expect(filtered.length, equals(1));
        expect(filtered[0].label, equals('Apple'));
      });

      test('filters by partial match', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          'err',
          isUserEditing: true,
        );

        expect(filtered.length, equals(3));
        expect(filtered.any((item) => item.label == 'Fruits'), isTrue);
        expect(filtered.any((item) => item.label == 'Cherry'), isTrue);
        expect(filtered.any((item) => item.label == 'Elderberry'), isTrue);
      });

      test('returns empty list when no matches', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          'xyz',
          isUserEditing: true,
        );

        expect(filtered, isEmpty);
      });
    });

    group('getFiltered - Group Headers', () {
      test('header labels alone do not count as matching rows', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          'fruit',
          isUserEditing: true,
        );

        expect(filtered, isEmpty);
      });

      test('includes group headers when not filtering', () {
        final filtered = filterUtils.getFiltered(
          testItems,
          '',
          isUserEditing: true,
        );

        expect(filtered.any((item) => item is ItemDropperGroupHeader), isTrue);
      });
    });

    group('getFiltered - Exclude Values', () {
      test('excludes specified values', () {
        final excludeValues = {'1', '2'};

        final filtered = filterUtils.getFiltered(
          testItems,
          '',
          isUserEditing: true,
          excludeValues: excludeValues,
        );

        expect(
          filtered.whereType<ItemDropperItem<String>>().any(
            (item) => item.value == '1',
          ),
          isFalse,
        );
        expect(
          filtered.whereType<ItemDropperItem<String>>().any(
            (item) => item.value == '2',
          ),
          isFalse,
        );
        expect(
          filtered.whereType<ItemDropperItem<String>>().any(
            (item) => item.value == '3',
          ),
          isTrue,
        );
      });

      test('excludes values work with search text', () {
        final excludeValues = {'1'};

        final filtered = filterUtils.getFiltered(
          testItems,
          'a',
          isUserEditing: true,
          excludeValues: excludeValues,
        );

        // Should match 'Apple' and 'Banana' and 'Date', but exclude 'Apple' ('1')
        expect(
          filtered.whereType<ItemDropperItem<String>>().any(
            (item) => item.value == '1',
          ),
          isFalse,
        );
        expect(
          filtered.whereType<ItemDropperItem<String>>().any(
            (item) => item.value == '2',
          ),
          isTrue,
        ); // Banana
        expect(
          filtered.whereType<ItemDropperItem<String>>().any(
            (item) => item.value == '4',
          ),
          isTrue,
        ); // Date
      });

      test('always includes group headers regardless of exclude', () {
        final excludeValues = {'h1'};

        final filtered = filterUtils.getFiltered(
          testItems,
          '',
          isUserEditing: true,
          excludeValues: excludeValues,
        );

        // Group headers should be included
        expect(filtered.any((item) => item is ItemDropperGroupHeader), isTrue);
      });
    });

    group('Current inputs and compatibility hooks', () {
      test('repeated searches return equal fresh results', () {
        final filtered1 = filterUtils.getFiltered(
          testItems,
          'app',
          isUserEditing: true,
        );

        final filtered2 = filterUtils.getFiltered(
          testItems,
          'app',
          isUserEditing: true,
        );

        expect(filtered2, equals(filtered1));
        expect(filtered2, isNot(same(filtered1)));
      });

      test('uses the current search text', () {
        final filtered1 = filterUtils.getFiltered(
          testItems,
          'app',
          isUserEditing: true,
        );

        final filtered2 = filterUtils.getFiltered(
          testItems,
          'ban',
          isUserEditing: true,
        );

        expect(identical(filtered1, filtered2), isFalse);
        expect(filtered2.length, equals(1));
        expect(filtered2[0].label, equals('Banana'));
      });

      test('uses the current excluded values', () {
        final first = filterUtils.getFiltered(
          testItems,
          'a',
          isUserEditing: true,
          excludeValues: {'1'},
        );
        final second = filterUtils.getFiltered(
          testItems,
          'a',
          isUserEditing: true,
          excludeValues: {'2'},
        );

        expect(
          first.whereType<ItemDropperItem<String>>().map((item) => item.value),
          isNot(contains('1')),
        );
        expect(
          second.whereType<ItemDropperItem<String>>().map((item) => item.value),
          contains('1'),
        );
        expect(
          second.whereType<ItemDropperItem<String>>().map((item) => item.value),
          isNot(contains('2')),
        );
      });

      test('reads in-place changes to the excluded-values set', () {
        final excludedValues = {'1'};
        filterUtils.getFiltered(
          testItems,
          'a',
          isUserEditing: true,
          excludeValues: excludedValues,
        );

        excludedValues
          ..clear()
          ..add('2');
        final filtered = filterUtils.getFiltered(
          testItems,
          'a',
          isUserEditing: true,
          excludeValues: excludedValues,
        );

        expect(
          filtered.whereType<ItemDropperItem<String>>().map(
            (item) => item.value,
          ),
          contains('1'),
        );
        expect(
          filtered.whereType<ItemDropperItem<String>>().map(
            (item) => item.value,
          ),
          isNot(contains('2')),
        );
      });

      test('reads replacement items on the next call', () {
        final first = filterUtils.getFiltered(
          testItems,
          'app',
          isUserEditing: true,
        );
        final replacementItems = [
          ItemDropperItem<String>(value: '7', label: 'Application'),
        ];

        final second = filterUtils.getFiltered(
          replacementItems,
          'app',
          isUserEditing: true,
        );

        expect(second, isNot(same(first)));
        expect(second.whereType<ItemDropperItem<String>>().single.value, '7');
      });
    });

    group('Item arguments', () {
      test('reads replacement lists without requiring initialization', () {
        final newItems = [
          ItemDropperItem<String>(value: '1', label: 'Orange'),
          ItemDropperItem<String>(value: '2', label: 'Grape'),
        ];

        final filtered = filterUtils.getFiltered(
          newItems,
          'ora',
          isUserEditing: true,
        );

        expect(filtered.length, equals(1));
        expect(filtered[0].label, equals('Orange'));
      });

      test('accepts the same list for different queries', () {
        filterUtils.getFiltered(testItems, 'app', isUserEditing: true);

        // Call again with same reference
        final filtered = filterUtils.getFiltered(
          testItems,
          'ban',
          isUserEditing: true,
        );

        expect(filtered.length, equals(1));
        expect(filtered[0].label, equals('Banana'));
      });
    });

    group('Edge Cases', () {
      test('handles empty items list', () {
        final filtered = filterUtils.getFiltered(
          [],
          'test',
          isUserEditing: true,
        );

        expect(filtered, isEmpty);
      });

      test('handles special characters in search', () {
        final items = [
          ItemDropperItem<String>(value: '1', label: 'Test (Item)'),
          ItemDropperItem<String>(value: '2', label: 'Test Item'),
        ];

        final filtered = filterUtils.getFiltered(
          items,
          '(item)',
          isUserEditing: true,
        );

        expect(filtered.length, equals(1));
        expect(filtered[0].label, equals('Test (Item)'));
      });

      test('handles items with same label', () {
        final items = [
          ItemDropperItem<String>(value: '1', label: 'Apple'),
          ItemDropperItem<String>(value: '2', label: 'Apple'),
        ];

        final filtered = filterUtils.getFiltered(
          items,
          'app',
          isUserEditing: true,
        );

        expect(filtered.length, equals(2));
      });
    });
  });
}
