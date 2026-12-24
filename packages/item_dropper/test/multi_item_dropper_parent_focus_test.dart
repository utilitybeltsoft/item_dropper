import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

final chipRemoveButtons = find.byWidgetPredicate(
  (widget) =>
      widget is Tooltip && widget.message?.startsWith('Remove ') == true,
);

void main() {
  const apple = ItemDropperItem<String>(value: 'a', label: 'Apple');
  const banana = ItemDropperItem<String>(value: 'b', label: 'Banana');
  const cherry = ItemDropperItem<String>(value: 'c', label: 'Cherry');
  for (final inPlace in [false, true]) {
    testWidgets('parent reorders chips (in-place: $inPlace)', (tester) async {
      var selection = [apple, banana, cherry];
      final changes = <List<ItemDropperItem<String>>>[];
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return MultiItemDropper<String>(
                  items: const [apple, banana, cherry],
                  selectedItems: selection,
                  isSelectionControlled: true,
                  onChanged: (items) {
                    changes.add(items);
                    setState(() => selection = items);
                  },
                  sizing: ItemDropperSizing(width: 400),
                );
              },
            ),
          ),
        ),
      );
      rebuild(() {
        if (inPlace) {
          selection.insert(0, selection.removeLast());
        } else {
          selection = [cherry, apple, banana];
        }
      });
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(
        tester
            .widgetList<Text>(find.byType(Text))
            .map((text) => text.data)
            .where((label) => ['Apple', 'Banana', 'Cherry'].contains(label)),
        ['Cherry', 'Apple', 'Banana'],
      );
      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(changes, [
        [cherry, banana],
      ]);
    });
  }
  for (final key in [LogicalKeyboardKey.backspace, LogicalKeyboardKey.delete]) {
    for (final scenario in ['replace', 'shrink', 'grow', 'clear']) {
      testWidgets('parent $scenario then ${key.keyLabel} uses current chips', (
        tester,
      ) async {
        var selection = [apple, banana];
        final changes = <List<ItemDropperItem<String>>>[];
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return MultiItemDropper<String>(
                    items: const [apple, banana, cherry],
                    selectedItems: selection,
                    isSelectionControlled: true,
                    onChanged: (items) {
                      changes.add(items);
                      setState(() => selection = items);
                    },
                    sizing: ItemDropperSizing(width: 400),
                  );
                },
              ),
            ),
          ),
        );
        await tester.tap(find.text('Banana'));
        await tester.pumpAndSettle();
        expect(chipRemoveButtons, findsNWidgets(2));
        final incoming = switch (scenario) {
          'replace' => [cherry, banana],
          'shrink' => [cherry],
          'grow' => [apple, banana, cherry],
          _ => <ItemDropperItem<String>>[],
        };
        rebuild(() => selection = incoming);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(changes, isEmpty);
        expect(chipRemoveButtons, findsNWidgets(incoming.length));
        if (incoming.isEmpty) {
          await tester.tap(find.byType(TextField));
        } else {
          // Focus the displayed chip, whose index may refer to a different item now.
          await tester.tap(find.text('Cherry').first);
        }
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          changes,
          incoming.isEmpty
              ? isEmpty
              : [incoming.where((it) => it != cherry).toList()],
        );
      });
    }
  }
}
