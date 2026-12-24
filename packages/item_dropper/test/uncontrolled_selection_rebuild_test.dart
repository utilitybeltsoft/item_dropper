import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

import 'support/material_tooltip_finder.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple');
const _banana = ItemDropperItem(value: 'b', label: 'Banana');

void main() {
  for (final multi in [false, true]) {
    for (final change in ['theme', 'items', 'disabled']) {
      testWidgets(
        'uncontrolled selection survives parent update: multi=$multi $change',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          var dark = false;
          var enabled = true;
          var items = [_apple, _banana];
          final changes = <List<ItemDropperItem<String>>>[];
          late StateSetter rebuild;
          await tester.pumpWidget(
            StatefulBuilder(
              builder: (_, setState) {
                rebuild = setState;
                return MaterialApp(
                  theme: dark ? ThemeData.dark() : ThemeData.light(),
                  home: Scaffold(
                    body: multi
                        ? MultiItemDropper<String>(
                            items: items,
                            enabled: enabled,
                            controller: controller,
                            onChanged: (items) => changes.add(List.of(items)),
                            sizing: ItemDropperSizing(width: 300),
                          )
                        : SingleItemDropper<String>(
                            items: items,
                            enabled: enabled,
                            controller: controller,
                            onChanged: (item) =>
                                changes.add(item == null ? [] : [item]),
                            sizing: ItemDropperSizing(width: 300),
                          ),
                  ),
                );
              },
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          await tester.tap(find.text('Apple').last);
          await tester.pumpAndSettle();
          controller.close();
          await tester.pumpAndSettle();
          rebuild(() {
            switch (change) {
              case 'theme':
                dark = true;
              case 'items':
                items = [
                  _apple,
                  _banana,
                  const ItemDropperItem(value: 'c', label: 'Cherry'),
                ];
              case 'disabled':
                enabled = false;
            }
          });
          await tester.pumpAndSettle();
          if (multi) {
            expect(find.text('Apple'), findsOneWidget);
          } else {
            expect(
              tester.widget<TextField>(find.byType(TextField)).controller!.text,
              'Apple',
            );
          }
          expect(changes, [
            [_apple],
          ]);
          if (!enabled) {
            rebuild(() => enabled = true);
            await tester.pumpAndSettle();
          }
          controller.clear();
          await tester.pumpAndSettle();
          expect(changes, [
            [_apple],
            <ItemDropperItem<String>>[],
          ]);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'multi still accepts controlled clears, in-place edits and control changes',
    (tester) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      List<ItemDropperItem<String>>? selection;
      var notifications = 0;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setState) {
                rebuild = setState;
                return MultiItemDropper<String>(
                  items: [_apple, _banana],
                  controller: controller,
                  selectedItems: selection,
                  isSelectionControlled: true,
                  onChanged: (_) => notifications++,
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apple').last);
      await tester.pumpAndSettle();
      expect(byMaterialTooltip('Remove Apple'), findsOneWidget);
      rebuild(() => selection = []);
      await tester.pumpAndSettle();
      expect(byMaterialTooltip('Remove Apple'), findsNothing);
      rebuild(() => selection = [_banana]);
      await tester.pumpAndSettle();
      expect(byMaterialTooltip('Remove Banana'), findsOneWidget);
      rebuild(() => selection!.add(_apple));
      await tester.pumpAndSettle();
      expect(byMaterialTooltip('Remove Apple'), findsOneWidget);
      rebuild(() => selection = null);
      await tester.pumpAndSettle();
      expect(byMaterialTooltip('Remove Apple'), findsNothing);
      expect(byMaterialTooltip('Remove Banana'), findsNothing);
      expect(notifications, 1); // Parent-controlled updates remain silent.
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('multi controlled null means empty on every rebuild', (
    tester,
  ) async {
    final controller = ItemDropperController();
    addTearDown(controller.dispose);
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              rebuild = setState;
              return MultiItemDropper<String>(
                items: [_apple, _banana],
                controller: controller,
                selectedItems: null,
                isSelectionControlled: true,
                typingMode: ItemDropperTypingMode.browse,
                sizing: const ItemDropperSizing(width: 300),
                onChanged: (_) {},
              );
            },
          ),
        ),
      ),
    );
    controller.open();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple').last);
    await tester.pumpAndSettle();
    expect(byMaterialTooltip('Remove Apple'), findsOneWidget);
    rebuild(() {});
    await tester.pumpAndSettle();
    expect(byMaterialTooltip('Remove Apple'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multi uncontrolled mode ignores later parent list changes', (
    tester,
  ) async {
    late StateSetter rebuild;
    var selected = <ItemDropperItem<String>>[_apple];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              rebuild = setState;
              return MultiItemDropper<String>(
                items: [_apple, _banana],
                selectedItems: selected,
                isSelectionControlled: false,
                sizing: const ItemDropperSizing(width: 300),
                onChanged: (_) {},
              );
            },
          ),
        ),
      ),
    );
    expect(byMaterialTooltip('Remove Apple'), findsOneWidget);
    rebuild(() => selected = []);
    await tester.pumpAndSettle();
    expect(byMaterialTooltip('Remove Apple'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
