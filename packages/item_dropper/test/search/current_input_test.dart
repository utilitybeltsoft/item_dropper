import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

import '../support/material_tooltip_finder.dart';

Finder _label(String value) => find.text(value, findRichText: true);

void main() {
  testWidgets(
    'single browses all items after adding a label without saving it',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: const [
                ItemDropperItem(value: 'a', label: 'Apple'),
                ItemDropperItem(value: 'b', label: 'Banana'),
              ],
              typingMode: ItemDropperTypingMode.typing,
              onAddItem: (text) => ItemDropperItem(value: 'new', label: text),
              onChanged: (_) {},
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      await tester.enterText(field, 'Ap');
      await tester.pumpAndSettle();
      expect(_label('Apple'), findsOneWidget);
      expect(_label('Banana'), findsNothing);
      await tester.tap(find.text('Add "Ap"'));
      await tester.pumpAndSettle();

      // The field now displays the same text as a committed selection.
      expect(tester.widget<TextField>(field).controller!.text, 'Ap');
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(find.text('Add "Ap"'), findsNothing);
      expect(_label('Apple'), findsOneWidget);
      expect(_label('Banana'), findsOneWidget);
    },
  );

  testWidgets('search policy follows current query and selected choices', (
    tester,
  ) async {
    final queries = <String>{};
    final search = ItemDropperSearch<String>(
      filter: (item, query) {
        queries.add(query);
        return item.label.toLowerCase().contains(query.toLowerCase());
      },
    );
    const apple = ItemDropperItem(value: 'a', label: 'Apple');
    const banana = ItemDropperItem(value: 'b', label: 'Banana');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MultiItemDropper<String>(
            items: const [apple, banana],
            typingMode: ItemDropperTypingMode.typing,
            search: search,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 300),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'app');
    await tester.pumpAndSettle();
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Banana'), findsNothing);
    await tester.enterText(find.byType(TextField), 'ban');
    await tester.pumpAndSettle();
    expect(find.text('Apple'), findsNothing);
    await tester.tap(find.text('Banana'));
    await tester.pumpAndSettle();
    final popup = find.byKey(const ValueKey('follower_300.0'));
    expect(
      find.descendant(of: popup, matching: find.text('Apple')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: popup, matching: find.text('Banana')),
      findsNothing,
    );
    expect(byMaterialTooltip('Remove Banana'), findsOneWidget);
    expect(queries, containsAll(['app', 'ban']));
    expect(tester.takeException(), isNull);
  });

  for (final multi in [false, true]) {
    testWidgets(
      '${multi ? 'multi' : 'single'} search policy reads in-place items on parent updates',
      (tester) async {
        final queries = <String>{};
        final search = ItemDropperSearch<String>(
          filter: (item, query) {
            queries.add(query);
            return item.label.toLowerCase().contains(query.toLowerCase());
          },
        );
        final items = [const ItemDropperItem(value: 'a', label: 'Apple')];
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return multi
                      ? MultiItemDropper<String>(
                          typingMode: ItemDropperTypingMode.typing,
                          items: items,
                          onChanged: (_) {},
                          search: search,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: items,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: (_) {},
                          search: search,
                          sizing: ItemDropperSizing(width: 300),
                        );
                },
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.enterText(find.byType(TextField), 'ap');
        await tester.pumpAndSettle();
        expect(_label('Apple'), findsOneWidget);
        rebuild(() {
          items[0] = const ItemDropperItem(value: 'a', label: 'Pear');
          items.add(const ItemDropperItem(value: 'b', label: 'Apricot'));
        });
        await tester.pumpAndSettle();
        expect(_label('Apple'), findsNothing);
        expect(_label('Apricot'), findsOneWidget);
        expect(queries, contains('ap'));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
