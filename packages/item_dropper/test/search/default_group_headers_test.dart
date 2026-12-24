import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _first = ItemDropperGroupHeader(label: 'First group');
const _apple = ItemDropperItem(value: 'a', label: 'Match Apple');
const _berry = ItemDropperItem(value: 'b', label: 'Match Berry');
const _last = ItemDropperGroupHeader(label: 'Last group');
const _date = ItemDropperItem(value: 'd', label: 'Match Date');
const _ungrouped = ItemDropperItem(value: 'u', label: 'Match ungrouped');
const List<ItemDropperRow<String>> _items = [
  _ungrouped,
  _first,
  _apple,
  _berry,
  ItemDropperGroupHeader(label: 'Nonmatching group'),
  ItemDropperItem(value: 'other', label: 'Other'),
  ItemDropperGroupHeader(label: 'Empty group'),
  _last,
  _date,
];

Widget _demo(
  bool multi, {
  ItemDropperSearch<String>? search,
  List<ItemDropperItem<String>> selected = const [],
}) => MaterialApp(
  home: Scaffold(
    body: multi
        ? MultiItemDropper<String>(
            items: _items,
            typingMode: ItemDropperTypingMode.typing,
            search: search,
            selectedItems: selected,
            isSelectionControlled: true,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 300, maxDropdownHeight: 500),
          )
        : SingleItemDropper<String>(
            items: _items,
            typingMode: ItemDropperTypingMode.typing,
            search: search,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 300, maxDropdownHeight: 500),
          ),
  ),
);

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'search policy retains headers by default and honors explicit false',
    () {
      expect(const ItemDropperSearch<String>().retainGroupHeaders, isTrue);
      expect(const ItemDropperSearch<String>().foldDiacritics, isTrue);
      expect(const ItemDropperSearch<String>().highlightMatches, isTrue);
      expect(
        const ItemDropperSearch<String>(retainGroupHeaders: false)
            .retainGroupHeaders,
        isFalse,
      );
    },
  );

  for (final multi in [false, true]) {
    final policies = <String, ItemDropperSearch<String>?>{
      'omitted policy': null,
      'default policy': const ItemDropperSearch(),
      'explicit true': const ItemDropperSearch(retainGroupHeaders: true),
      'explicit false': const ItemDropperSearch(retainGroupHeaders: false),
    };
    for (final entry in policies.entries) {
      testWidgets('matching groups: multi=$multi ${entry.key}', (tester) async {
        await tester.pumpWidget(_demo(multi, search: entry.value));
        await _search(tester, 'match');
        final retained = entry.value?.retainGroupHeaders ?? true;
        expect(
          find.text('First group'),
          retained ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Last group'),
          retained ? findsOneWidget : findsNothing,
        );
        expect(find.text('Nonmatching group'), findsNothing);
        expect(find.text('Empty group'), findsNothing);
        for (final label in [
          'Match ungrouped',
          'Match Apple',
          'Match Berry',
          'Match Date',
        ]) {
          expect(find.text(label), findsOneWidget);
        }
        if (retained) {
          expect(
            tester.getTopLeft(find.text('First group')).dy,
            lessThan(tester.getTopLeft(find.text('Match Apple')).dy),
          );
          expect(
            tester.getTopLeft(find.text('Last group')).dy,
            lessThan(tester.getTopLeft(find.text('Match Date')).dy),
          );
        }
        // A header label cannot make its empty/nonmatching group a result.
        await _search(tester, 'Empty');
        expect(find.text('Empty group'), findsNothing);
        expect(find.text('No results found'), findsOneWidget);
      });
    }

    testWidgets(
      'false can be replaced by omitted policy while searching: multi=$multi',
      (tester) async {
        await tester.pumpWidget(
          _demo(
            multi,
            search: const ItemDropperSearch(retainGroupHeaders: false),
          ),
        );
        await _search(tester, 'Match');
        expect(find.text('First group'), findsNothing);
        await tester.pumpWidget(_demo(multi));
        await tester.pumpAndSettle();
        expect(find.text('First group'), findsOneWidget);
        expect(find.text('Last group'), findsOneWidget);
      },
    );
  }

  testWidgets('multi omits groups whose matching rows are all selected', (
    tester,
  ) async {
    await tester.pumpWidget(_demo(true, selected: const [_apple, _berry]));
    await _search(tester, 'Match');
    expect(find.text('First group'), findsNothing);
    expect(find.text('Last group'), findsOneWidget);
    final scroll = tester
        .widget<ListView>(
          find.descendant(
            of: find.byType(CompositedTransformFollower),
            matching: find.byType(ListView),
          ),
        )
        .controller!;
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('Match Date'), findsOneWidget);
    // Excluding every match leaves no orphan header or selectable result.
    await tester.pumpWidget(
      _demo(true, selected: const [_apple, _berry, _date, _ungrouped]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Last group'), findsNothing);
    expect(find.text('No results found'), findsOneWidget);
  });
}
