import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_filter_utils.dart';
import 'package:item_dropper/src/utils/item_dropper_search_text.dart';

void main() {
  for (final sample in [
    ('Café', 'cafe'),
    ('Cafe\u0301', 'CAFÉ'),
    ('Cafe', 'café'),
    ('Ångström', 'angstrom'),
    ('Ắngström', 'angstrom'),
    ('Αθήνα', 'αθηνα'),
    ('👩🏽‍💻 Café', 'cafe'),
    ('c\u0327\u0301', 'c'),
  ]) {
    test('folds canonical accents: ${sample.$1} / ${sample.$2}', () {
      final item = ItemDropperItem(value: 'value', label: sample.$1);
      final filter = ItemDropperFilterUtils<String>()
        ..configureSearch(const ItemDropperSearch(foldDiacritics: true));
      expect(filter.getFiltered([item], sample.$2, isUserEditing: true), [
        item,
      ]);
      expect(item.label, sample.$1);
    });
  }

  test('folding is enabled by default and can be disabled explicitly', () {
    const item = ItemDropperItem(value: 'cafe', label: 'Café');
    final filter = ItemDropperFilterUtils<String>();
    expect(filter.getFiltered([item], 'cafe', isUserEditing: true), [item]);
    filter.configureSearch(const ItemDropperSearch());
    expect(filter.getFiltered([item], 'cafe', isUserEditing: true), [item]);
    filter.configureSearch(const ItemDropperSearch(foldDiacritics: false));
    expect(filter.getFiltered([item], 'cafe', isUserEditing: true), isEmpty);
  });

  test('empty queries, mark-only queries, and non-decomposing letters', () {
    const item = ItemDropperItem(value: 'word', label: 'øß');
    final filter = ItemDropperFilterUtils<String>()
      ..configureSearch(const ItemDropperSearch(foldDiacritics: true));
    expect(filter.getFiltered([item], '  ', isUserEditing: true), [item]);
    for (final query in ['\u0301', 'o', 'ss']) {
      expect(filter.getFiltered([item], query, isUserEditing: true), isEmpty);
    }
    expect(
      ItemDropperSearchText.normalize('👩🏽‍💻', foldDiacritics: true),
      '👩🏽‍💻',
    );
  });

  test(
    'folding preserves grouping, source order and selected-value exclusions',
    () {
      const header = ItemDropperGroupHeader(label: 'Drinks');
      const cafe = ItemDropperItem(value: 'a', label: 'Café');
      const other = ItemDropperItem(
        value: 'b',
        label: 'Cafe\u0301',
        isEnabled: false,
      );
      final List<ItemDropperRow<String>> rows = [header, cafe, other];
      final filter = ItemDropperFilterUtils<String>()
        ..configureSearch(
          const ItemDropperSearch(
            foldDiacritics: true,
            retainGroupHeaders: true,
          ),
        );
      expect(
        filter.getFiltered(
          rows,
          'cafe',
          isUserEditing: true,
          excludeValues: {'a'},
        ),
        [header, other],
      );
      expect(rows, [header, cafe, other]);
    },
  );

  test('custom predicates and ranking receive the original query', () {
    final queries = <String>[];
    final filter = ItemDropperFilterUtils<String>()
      ..configureSearch(
        ItemDropperSearch(
          foldDiacritics: true,
          filter: (item, query) {
            queries.add(query);
            return true;
          },
          compare: (a, b, query) {
            queries.add(query);
            return 0;
          },
        ),
      );
    const rows = [
      ItemDropperItem(value: 'a', label: 'Not a match'),
      ItemDropperItem(value: 'b', label: 'Another'),
    ];
    expect(filter.getFiltered(rows, ' CAFÉ ', isUserEditing: true), rows);
    expect(queries, isNotEmpty);
    expect(queries.every((query) => query == 'CAFÉ'), isTrue);
  });

  for (final multi in [false, true]) {
    testWidgets(
      'folding updates live and selects original labels: multi=$multi',
      (tester) async {
        var policy = const ItemDropperSearch<String>(foldDiacritics: false);
        late StateSetter rebuild;
        final changes = <String>[];
        const item = ItemDropperItem(value: 'resume', label: 'Résumé');
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  return multi
                      ? MultiItemDropper<String>(
                          items: [item],
                          typingMode: ItemDropperTypingMode.typing,
                          search: policy,
                          onChanged: (items) => changes.add(items.single.label),
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: [item],
                          typingMode: ItemDropperTypingMode.typing,
                          search: policy,
                          onChanged: (item) => changes.add(item!.label),
                          sizing: ItemDropperSizing(width: 300),
                        );
                },
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'resume');
        await tester.pumpAndSettle();
        expect(find.text('No results found'), findsOneWidget);
        rebuild(() => policy = const ItemDropperSearch());
        await tester.pumpAndSettle();
        expect(find.text('Résumé'), findsOneWidget);
        expect(find.text('No results found'), findsNothing);
        rebuild(() => policy = const ItemDropperSearch(foldDiacritics: false));
        await tester.pumpAndSettle();
        expect(find.text('No results found'), findsOneWidget);
        rebuild(() => policy = const ItemDropperSearch());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Résumé'));
        await tester.pumpAndSettle();
        expect(changes, ['Résumé']);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'folding never rewrites or filters remote queries: multi=$multi',
      (tester) async {
        final queries = <String>[];
        final policy = ItemDropperSearch<String>(
          foldDiacritics: true,
          debounce: Duration.zero,
          load: (query) async {
            queries.add(query);
            return [
              const ItemDropperItem(value: 'remote', label: 'Server choice'),
            ];
          },
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: multi
                  ? MultiItemDropper<String>(
                      items: [],
                      typingMode: ItemDropperTypingMode.typing,
                      search: policy,
                      onChanged: (_) {},
                      sizing: ItemDropperSizing(width: 300),
                    )
                  : SingleItemDropper<String>(
                      items: [],
                      typingMode: ItemDropperTypingMode.typing,
                      search: policy,
                      onChanged: (_) {},
                      sizing: ItemDropperSizing(width: 300),
                    ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), ' CAFÉ ');
        await tester.pumpAndSettle();
        expect(queries.last, 'CAFÉ');
        expect(find.text('Server choice'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
