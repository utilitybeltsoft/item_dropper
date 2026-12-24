import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_popup_item_builder.dart';

void main() {
  group('ItemDropperPopupItemBuilder', () {
    for (final previous in ['none', 'header', 'item']) {
      testWidgets(
        'resolved builder uses current list for header after $previous',
        (tester) async {
          const header = ItemDropperGroupHeader(label: 'Fruit');
          final List<ItemDropperRow<String>> items = [
            if (previous != 'none')
              previous == 'header'
                  ? const ItemDropperGroupHeader(label: 'Previous')
                  : const ItemDropperItem<String>(
                      value: 'previous',
                      label: 'Previous',
                    ),
            header,
          ];
          final builder = ItemDropperPopupItemBuilder.resolve(
            items: items,
            popupGroupHeaderStyle: const TextStyle(
              fontSize: 16,
              color: Colors.orange,
            ),
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 200,
                  height: 40,
                  child: Builder(
                    builder: (context) =>
                        builder(context, items.length - 1, false),
                  ),
                ),
              ),
            ),
          );
          expect(
            find.byType(Positioned),
            previous == 'item' ? findsOneWidget : findsNothing,
          );
          expect(tester.widget<Text>(find.text('Fruit')).style?.fontSize, 16);
          expect(
            tester.widget<Text>(find.text('Fruit')).style?.color,
            Colors.orange,
          );
        },
      );
    }

    testWidgets('custom builder takes precedence over default row rendering', (
      tester,
    ) async {
      const item = ItemDropperItem(
        value: 'apple',
        label: 'Apple',
        isDeletable: true,
      );
      ItemDropperItem<String>? received;
      bool? selected;
      final builder = ItemDropperPopupItemBuilder.resolve<String>(
        items: [item],
        popupTextStyle: const TextStyle(fontSize: 30),
        customBuilder: (context, entry, isSelected) {
          received = entry;
          selected = isSelected;
          return const Text('Custom row');
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(builder: (context) => builder(context, 0, true)),
          ),
        ),
      );
      expect(received, item);
      expect(selected, isTrue);
      expect(find.text('Custom row'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('renders deletable item with delete icon', (tester) async {
      final item = ItemDropperItem<String>(
        value: 'apple',
        label: 'Apple',
        isDeletable: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ItemDropperPopupItemBuilder.build(context, item, false);
              },
            ),
          ),
        ),
      );

      expect(find.text('Apple'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('renders disabled item with disabled text color', (
      tester,
    ) async {
      final item = ItemDropperItem<String>(
        value: 'apple',
        label: 'Apple',
        isEnabled: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ItemDropperPopupItemBuilder.build(
                  context,
                  item,
                  false,
                  popupTextStyle: const TextStyle(fontSize: 18),
                );
              },
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('Apple'));
      expect(text.style?.fontSize, 18);
      expect(
        text.style?.color,
        Theme.of(tester.element(find.text('Apple'))).colorScheme.onSurface
            .withValues(alpha: 0.38),
      );
    });

    testWidgets('renders separator before group header when needed', (
      tester,
    ) async {
      final item = ItemDropperGroupHeader(label: 'Fruit');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 40,
              width: 200,
              child: Builder(
                builder: (context) {
                  return ItemDropperPopupItemBuilder.build(
                    context,
                    item,
                    false,
                    hasPreviousItem: true,
                    previousItemIsGroupHeader: false,
                  );
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('Fruit'), findsOneWidget);
      expect(find.byType(Positioned), findsOneWidget);
    });
  });
}
