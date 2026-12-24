import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const apple = ItemDropperItem(value: 'a', label: 'Apple');
const noResults = 'No matching choices';
const loc = ItemDropperLocalizations(noResultsFound: noResults);

Widget demo({
  bool multi = false,
  List<ItemDropperItem<String>> selected = const [],
  int? maxSelected,
  List<ItemDropperItem<String>> items = const [apple],
  ItemDropperController? controller,
  ItemDropperSearch<String>? search,
  ItemDropperItem<String>? Function(String)? onAddItem,
}) => MaterialApp(
  home: Scaffold(
    body: multi
        ? MultiItemDropper<String>(
            typingMode: ItemDropperTypingMode.typing,
            items: items,
            selectedItems: selected,
            maxSelected: maxSelected,
            controller: controller,
            search: search,
            localizations: loc,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 300),
          )
        : SingleItemDropper<String>(
            items: items,
            typingMode: ItemDropperTypingMode.typing,
            controller: controller,
            search: search,
            localizations: loc,
            onAddItem: onAddItem,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 300),
          ),
  ),
);

void main() {
  for (final multi in [false, true]) {
    for (final custom in [false, true]) {
      testWidgets(
        'local empty feedback and recovery: multi=$multi custom=$custom',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            demo(
              multi: multi,
              controller: controller,
              search: custom
                  ? ItemDropperSearch<String>(
                      filter: (item, query) => item.value.startsWith(query),
                    )
                  : null,
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          expect(find.text('Apple'), findsOneWidget);
          await tester.enterText(find.byType(TextField), 'typo');
          await tester.pumpAndSettle();
          expect(find.text(noResults), findsOneWidget);
          expect(find.text('Apple'), findsNothing);
          expect(find.byIcon(Icons.arrow_drop_up), findsOneWidget);
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
          expect(find.text(noResults), findsOneWidget);
          await tester.enterText(find.byType(TextField), 'a');
          await tester.pumpAndSettle();
          expect(find.text(noResults), findsNothing);
          expect(find.text('Apple'), findsOneWidget);
          await tester.enterText(find.byType(TextField), 'typo');
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.clear));
          await tester.pumpAndSettle();
          expect(find.text(noResults), findsNothing);
          expect(find.text('Apple'), findsOneWidget);
          await tester.enterText(find.byType(TextField), 'typo');
          await tester.pumpAndSettle();
          controller.close();
          await tester.pumpAndSettle();
          expect(find.text(noResults), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final multi in [false, true]) {
    for (final openWith in ['field', 'arrow', 'controller']) {
      testWidgets('opens empty choices: multi=$multi via $openWith', (
        tester,
      ) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          demo(multi: multi, items: [], controller: controller),
        );
        if (openWith == 'controller') {
          controller.open();
        } else {
          await tester.tap(
            openWith == 'field'
                ? find.byType(TextField)
                : find.byIcon(Icons.arrow_drop_down),
          );
        }
        await tester.pumpAndSettle();
        expect(find.text(noResults), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text(noResults), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('refreshes empty popup on parent changes: multi=$multi', (
      tester,
    ) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        demo(multi: multi, items: [], controller: controller),
      );
      controller.open();
      await tester.pumpAndSettle();
      expect(find.text(noResults), findsOneWidget);
      await tester.pumpWidget(demo(multi: multi, controller: controller));
      await tester.pumpAndSettle();
      expect(find.text(noResults), findsNothing);
      expect(find.text('Apple'), findsOneWidget);
      await tester.pumpWidget(
        demo(multi: multi, items: [], controller: controller),
      );
      await tester.pumpAndSettle();
      expect(find.text(noResults), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'multi shows empty feedback when all available items are selected',
    (tester) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        demo(multi: true, selected: [apple], controller: controller),
      );
      controller.open();
      await tester.pumpAndSettle();
      expect(find.text(noResults), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'typo');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(find.text(noResults), findsOneWidget);
      expect(find.byIcon(Icons.arrow_drop_up), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'multi max-selection feedback takes priority over empty feedback',
    (tester) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        demo(
          multi: true,
          selected: [apple],
          maxSelected: 1,
          controller: controller,
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      expect(find.text(loc.maxItemsReachedOverlay), findsOneWidget);
      expect(find.text(noResults), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('single offers add action instead of empty feedback', (
    tester,
  ) async {
    await tester.pumpWidget(demo(onAddItem: (_) => null));
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Pear');
    await tester.pumpAndSettle();
    expect(find.text('Add "Pear"'), findsOneWidget);
    expect(find.text(noResults), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
