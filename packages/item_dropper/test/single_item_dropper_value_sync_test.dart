import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  const apple = ItemDropperItem<String>(value: 'apple', label: 'Apple');
  const banana = ItemDropperItem<String>(value: 'banana', label: 'Banana');
  const items = [apple, banana];

  for (final focused in [false, true]) {
    testWidgets('parent clears selection and text (focused: $focused)', (
      tester,
    ) async {
      ItemDropperItem<String>? selection = apple;
      late StateSetter rebuild;
      final changes = <ItemDropperItem<String>?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return SingleItemDropper<String>(
                  items: items,
                  selectedItem: selection,
                  isSelectionControlled: true,
                  onChanged: changes.add,
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).controller!.text, 'Apple');
      if (focused) {
        await tester.tap(field);
        await tester.pumpAndSettle();
      }
      rebuild(() => selection = null);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(changes, isEmpty);

      // A later rebuild must not restore the old text or selection.
      rebuild(() {});
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(changes, isEmpty);
    });
  }

  for (final scenario in ['omitted', 'null', 'initial value']) {
    testWidgets(
      'unchanged parent selection preserves user choice ($scenario)',
      (tester) async {
        late StateSetter rebuild;
        final changes = <ItemDropperItem<String>?>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return scenario != 'omitted'
                      ? SingleItemDropper<String>(
                          items: items,
                          selectedItem: scenario == 'initial value'
                              ? banana
                              : null,
                          onChanged: changes.add,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: items,
                          onChanged: changes.add,
                          sizing: ItemDropperSizing(width: 300),
                        );
                },
              ),
            ),
          ),
        );
        final field = find.byType(TextField);
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apple'));
        await tester.pumpAndSettle();
        expect(changes, [apple]);

        rebuild(() {});
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).controller!.text, 'Apple');
        expect(changes, [apple]);

        // Clearing proves that the internal selection also survived rebuilding.
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();
        expect(changes, [apple, null]);
      },
    );
  }

  testWidgets('controlled null reapplies on an unchanged parent rebuild', (
    tester,
  ) async {
    late StateSetter rebuild;
    final changes = <ItemDropperItem<String>?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return SingleItemDropper<String>(
                items: items,
                selectedItem: null,
                isSelectionControlled: true,
                onChanged: changes.add,
                sizing: ItemDropperSizing(width: 300),
              );
            },
          ),
        ),
      ),
    );

    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'Apple');
    expect(changes, [apple]);

    rebuild(() {});
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(changes, [apple]);
    expect(tester.takeException(), isNull);
  });

  for (final initial in <ItemDropperItem<String>?>[null, apple]) {
    testWidgets(
      'controlled draft survives parent rebuilds: initial=${initial?.label}',
      (tester) async {
        late StateSetter rebuild;
        ItemDropperItem<String>? selection = initial;
        final changes = <ItemDropperItem<String>?>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return SingleItemDropper<String>(
                    items: items,
                    selectedItem: selection,
                    isSelectionControlled: true,
                    typingMode: ItemDropperTypingMode.typing,
                    onChanged: changes.add,
                    onSearchChanged: (_) => setState(() {}),
                    sizing: ItemDropperSizing(width: 300),
                  );
                },
              ),
            ),
          ),
        );

        final field = find.byType(TextField);
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.enterText(field, 'Ban');
        await tester.pumpAndSettle();
        final draft = tester.widget<TextField>(field).controller!.value;
        expect(draft.text, 'Ban');

        rebuild(() {});
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).controller!.value, draft);
        expect(changes, isEmpty);

        // An actual parent selection change still supersedes the draft.
        rebuild(() => selection = banana);
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).controller!.text, 'Banana');
        expect(changes, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('explicitly uncontrolled selection ignores later parent values', (
    tester,
  ) async {
    var selection = apple;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return SingleItemDropper<String>(
                items: items,
                selectedItem: selection,
                isSelectionControlled: false,
                onChanged: (_) {},
                sizing: ItemDropperSizing(width: 300),
              );
            },
          ),
        ),
      ),
    );

    rebuild(() => selection = banana);
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Apple',
    );
    expect(tester.takeException(), isNull);
  });
}
