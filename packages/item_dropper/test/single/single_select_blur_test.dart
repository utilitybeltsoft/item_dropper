import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  const apple = ItemDropperItem(value: 'apple', label: 'Apple');
  const banana = ItemDropperItem(value: 'banana', label: 'Banana');
  const blank = ItemDropperItem(value: 'blank', label: ' ');
  for (final (draft, expected) in [
    ('App', apple),
    ('Appxx', apple),
    ('Banana', banana),
    ('banana', banana),
    ('  Banana ', banana),
    (' APPLE ', apple),
    ('', null),
    ('   ', null),
  ]) {
    testWidgets('click-away validates draft "$draft" against committed Apple', (
      tester,
    ) async {
      final changes = <ItemDropperItem<String>?>[];
      final queries = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SingleItemDropper<String>(
                  items: const [apple, banana, blank],
                  selectedItem: apple,
                  typingMode: ItemDropperTypingMode.typing,
                  onChanged: changes.add,
                  onSearchChanged: queries.add,
                  sizing: ItemDropperSizing(width: 300),
                ),
                const SizedBox(height: 300),
                TextButton(onPressed: () {}, child: const Text('Outside')),
              ],
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.enterText(field, draft);
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(tester.widget<TextField>(field).controller!.text, draft);

      await tester.tap(find.text('Outside'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(field).controller!.text,
        expected?.label ?? '',
      );
      expect(changes, [if (expected != apple) expected]);
      expect(queries, [draft]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('clear and subsequent blur never select a blank label', (
    tester,
  ) async {
    final changes = <ItemDropperItem<String>?>[];
    final queries = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleItemDropper<String>(
            items: const [apple, blank],
            selectedItem: apple,
            onChanged: changes.add,
            onSearchChanged: queries.add,
            sizing: ItemDropperSizing(width: 300),
          ),
        ),
      ),
    );
    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(changes, [null]);

    tester.widget<TextField>(field).focusNode!.unfocus();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(changes, [null]);
    expect(queries, isEmpty);

    // An explicit choice of that same row must still survive focus loss.
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text(blank.label).last);
    await tester.pumpAndSettle();
    expect(changes, [null, blank]);
    expect(tester.widget<TextField>(field).controller!.text, blank.label);
  });
}
