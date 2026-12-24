import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  for (final controlled in [false, true]) {
    testWidgets(
      'selects a shorter prefix item on the first click (controlled: $controlled)',
      (tester) async {
        final items = [
          ItemDropperItem<String>(value: '1', label: 'chanin'),
          ItemDropperItem<String>(value: '2', label: 'Chanin 543C'),
          ItemDropperItem<String>(value: '3', label: 'G21'),
        ];
        final changes = <ItemDropperItem<String>?>[];
        ItemDropperItem<String>? selectedItem;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  void onChanged(ItemDropperItem<String>? item) {
                    changes.add(item);
                    if (controlled) {
                      setState(() => selectedItem = item);
                    }
                  }

                  return controlled
                      ? SingleItemDropper<String>(
                          items: items,
                          selectedItem: selectedItem,
                          onChanged: onChanged,
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: items,
                          onChanged: onChanged,
                          sizing: ItemDropperSizing(width: 300),
                        );
                },
              ),
            ),
          ),
        );

        final field = find.byType(TextField);
        for (final item in [items[1], items[0]]) {
          await tester.tap(field);
          await tester.pumpAndSettle();
          await tester.tap(find.text(item.label));
          await tester.pumpAndSettle();

          expect(changes.last, same(item));
          expect(tester.widget<TextField>(field).controller!.text, item.label);
        }
        expect(changes, [items[1], items[0]]);

        // Reopening must preserve the selection and show the full item list.
        await tester.tap(field);
        await tester.pumpAndSettle();
        expect(find.text('Chanin 543C'), findsOneWidget);
        expect(find.text('G21'), findsOneWidget);
        expect(changes, [items[1], items[0]]);
      },
    );
  }

  group('SingleItemDropper - Basic Functionality', () {
    testWidgets('should display items list', (WidgetTester tester) async {
      final List<ItemDropperRow<String>> items = [
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
        ItemDropperItem<String>(value: '3', label: 'Item 3'),
      ];

      // ignore: unused_local_variable
      ItemDropperItem<String>? selectedItem;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              onChanged: (item) => selectedItem = item,
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      // Tap to open dropdown
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Verify items are displayed
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 2'), findsOneWidget);
      expect(find.text('Item 3'), findsOneWidget);
    });

    testWidgets('should select an item when tapped', (
      WidgetTester tester,
    ) async {
      final List<ItemDropperRow<String>> items = [
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
      ];

      ItemDropperItem<String>? selectedItem;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              onChanged: (item) => selectedItem = item,
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      // Tap to open dropdown
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Tap on Item 1
      await tester.tap(find.text('Item 1'));
      await tester.pumpAndSettle();

      // Verify selection
      expect(selectedItem?.value, equals('1'));
      expect(selectedItem?.label, equals('Item 1'));
    });

    testWidgets('should display selected item in text field', (
      WidgetTester tester,
    ) async {
      final items = [
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              selectedItem: items[0],
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify selected item is displayed
      expect(find.text('Item 1'), findsWidgets);
    });

    testWidgets('should clear selection when clear button is tapped', (
      WidgetTester tester,
    ) async {
      final items = [
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
      ];

      ItemDropperItem<String>? selectedItem = items[0];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleItemDropper<String>(
                  items: items,
                  selectedItem: selectedItem,
                  onChanged: (item) {
                    setState(() => selectedItem = item);
                  },
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify initial state: TextField shows the selected item
      final textField = find.byType(TextField);
      expect(
        tester.widget<TextField>(textField).controller?.text,
        equals('Item 1'),
      );

      // Focus the field first (clear button may need focus to be enabled)
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Find clear button
      final clearIcon = find.byIcon(Icons.clear);
      expect(clearIcon, findsOneWidget);

      final iconButtonFinder = find.ancestor(
        of: clearIcon,
        matching: find.byType(IconButton),
      );
      expect(iconButtonFinder, findsOneWidget);

      await tester.tap(iconButtonFinder);
      await tester.pumpAndSettle();

      // Verify observable UI change: TextField text is cleared
      final controllerText =
          tester.widget<TextField>(textField).controller?.text ?? '';
      expect(
        controllerText,
        isEmpty,
        reason:
            'TextField should be empty after tapping clear button. Current text: "$controllerText"',
      );
    });
  });

  group('SingleItemDropper - Filtering', () {
    testWidgets('should filter items based on search text', (
      WidgetTester tester,
    ) async {
      final items = [
        ItemDropperItem<String>(value: '1', label: 'Apple'),
        ItemDropperItem<String>(value: '2', label: 'Banana'),
        ItemDropperItem<String>(value: '3', label: 'Cherry'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              typingMode: ItemDropperTypingMode.typing,
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      // Tap to focus
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Type 'App' to filter
      await tester.enterText(find.byType(TextField), 'App');
      await tester.pumpAndSettle();

      // Verify only Apple is shown
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Banana'), findsNothing);
      expect(find.text('Cherry'), findsNothing);
    });

    testWidgets('should show all items when search is cleared', (
      WidgetTester tester,
    ) async {
      final items = [
        ItemDropperItem<String>(value: '1', label: 'Apple'),
        ItemDropperItem<String>(value: '2', label: 'Banana'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              typingMode: ItemDropperTypingMode.typing,
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      // Tap to focus
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Type search text
      await tester.enterText(find.byType(TextField), 'App');
      await tester.pumpAndSettle();

      // Clear search
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();

      // Verify all items are shown
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Banana'), findsOneWidget);
    });
  });

  group('SingleItemDropper - Enabled/Disabled', () {
    testWidgets('should not accept focus when disabled', (
      WidgetTester tester,
    ) async {
      final items = [ItemDropperItem<String>(value: '1', label: 'Item 1')];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              enabled: false,
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Try to tap
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Verify dropdown doesn't open (no overlay)
      // The overlay should not be built when disabled
      expect(find.text('Item 1'), findsNothing);
    });

    testWidgets('should display disabled styling when disabled', (
      WidgetTester tester,
    ) async {
      final items = [ItemDropperItem<String>(value: '1', label: 'Item 1')];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              selectedItem: items[0],
              enabled: false,
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify widget is rendered (visual check would show greyed out)
      expect(find.byType(SingleItemDropper<String>), findsOneWidget);
    });

    testWidgets('should not select a disabled item when tapped', (
      WidgetTester tester,
    ) async {
      final items = [
        ItemDropperItem<String>(
          value: '1',
          label: 'Enabled 1',
          isEnabled: true,
        ),
        ItemDropperItem<String>(
          value: '2',
          label: 'Disabled 2',
          isEnabled: false,
        ),
      ];

      ItemDropperItem<String>? selectedItem;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              onChanged: (item) => selectedItem = item,
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Open overlay
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Tap the disabled item
      await tester.tap(find.text('Disabled 2'));
      await tester.pumpAndSettle();

      // Verify selection did not change to the disabled item
      expect(selectedItem, isNull);
    });
  });

  group('SingleItemDropper - Add Item Feature', () {
    testWidgets(
      'should show add item row when no matches and onAddItem provided',
      (WidgetTester tester) async {
        final items = [
          ItemDropperItem<String>(value: '1', label: 'Apple'),
          ItemDropperItem<String>(value: '2', label: 'Banana'),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleItemDropper<String>(
                items: items,
                typingMode: ItemDropperTypingMode.typing,
                onChanged: (_) {},
                onAddItem: (searchText) => ItemDropperItem<String>(
                  value: searchText,
                  label: searchText,
                ),
                sizing: ItemDropperSizing(width: 300),
              ),
            ),
          ),
        );

        // Tap to focus
        await tester.tap(find.byType(SingleItemDropper<String>));
        await tester.pumpAndSettle();

        // Type non-matching text
        await tester.enterText(find.byType(TextField), 'Orange');
        await tester.pumpAndSettle();

        // Verify add item row appears
        expect(find.textContaining('Add'), findsOneWidget);
      },
    );

    testWidgets('should call onAddItem when add row is selected', (
      WidgetTester tester,
    ) async {
      final items = [ItemDropperItem<String>(value: '1', label: 'Apple')];

      ItemDropperItem<String>? addedItem;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              typingMode: ItemDropperTypingMode.typing,
              onChanged: (_) {},
              onAddItem: (searchText) {
                final newItem = ItemDropperItem<String>(
                  value: searchText,
                  label: searchText,
                );
                addedItem = newItem;
                return newItem;
              },
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      // Tap to focus
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Type non-matching text
      await tester.enterText(find.byType(TextField), 'Orange');
      await tester.pumpAndSettle();

      // Tap add row
      await tester.tap(find.textContaining('Add'));
      await tester.pumpAndSettle();

      // Verify onAddItem was called
      expect(addedItem, isNotNull);
      expect(addedItem?.label, equals('Orange'));
    });

    testWidgets('should not show add item row when onAddItem is null', (
      WidgetTester tester,
    ) async {
      final items = [ItemDropperItem<String>(value: '1', label: 'Apple')];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              typingMode: ItemDropperTypingMode.typing,
              onChanged: (_) {},
              onAddItem: null,
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      // Tap to focus
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Type non-matching text
      await tester.enterText(find.byType(TextField), 'Orange');
      await tester.pumpAndSettle();

      // Verify add item row does not appear
      expect(find.textContaining('Add'), findsNothing);
    });
  });

  group('SingleItemDropper - Items List Updates', () {
    testWidgets('should update dropdown when items list changes', (
      WidgetTester tester,
    ) async {
      List<ItemDropperItem<String>> items = [
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleItemDropper<String>(
                  items: items,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      // Tap to open dropdown
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Verify initial items are displayed
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 2'), findsOneWidget);
      expect(find.text('Item 3'), findsNothing);

      // Update items list to add a new item
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                items = [
                  ItemDropperItem<String>(value: '1', label: 'Item 1'),
                  ItemDropperItem<String>(value: '2', label: 'Item 2'),
                  ItemDropperItem<String>(value: '3', label: 'Item 3'),
                ];
                return SingleItemDropper<String>(
                  items: items,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Close and reopen to see updated items
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 2'), findsOneWidget);
      expect(find.text('Item 3'), findsOneWidget);
    });

    testWidgets('should update dropdown when items list is replaced', (
      WidgetTester tester,
    ) async {
      List<ItemDropperItem<String>> items = [
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleItemDropper<String>(
                  items: items,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      // Tap to open dropdown
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Verify initial items are displayed
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 2'), findsOneWidget);
      expect(find.text('Apple'), findsNothing);
      expect(find.text('Banana'), findsNothing);

      // Replace items list with completely different items
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                items = [
                  ItemDropperItem<String>(value: 'a', label: 'Apple'),
                  ItemDropperItem<String>(value: 'b', label: 'Banana'),
                ];
                return SingleItemDropper<String>(
                  items: items,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Close and reopen to see updated items
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Verify new items are displayed, old items are gone
      expect(find.text('Item 1'), findsNothing);
      expect(find.text('Item 2'), findsNothing);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Banana'), findsOneWidget);
    });

    testWidgets('should update filtered results when items list changes', (
      WidgetTester tester,
    ) async {
      List<ItemDropperItem<String>> items = [
        ItemDropperItem<String>(value: '1', label: 'Apple'),
        ItemDropperItem<String>(value: '2', label: 'Banana'),
      ];
      final cherryPopupItem = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data ?? widget.textSpan?.toPlainText()) == 'Cherry',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleItemDropper<String>(
                  items: items,
                  typingMode: ItemDropperTypingMode.typing,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      // Tap to open dropdown and focus field
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Type to filter - need to clear first, then type
      await tester.enterText(find.byType(TextField), 'Cherry');
      await tester.pumpAndSettle();

      // No results for "Cherry": keep the popup open with empty feedback.
      expect(cherryPopupItem, findsNothing);
      expect(find.text('No results found'), findsOneWidget);

      // Update items list to include "Cherry"
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                items = [
                  ItemDropperItem<String>(value: '1', label: 'Apple'),
                  ItemDropperItem<String>(value: '2', label: 'Banana'),
                  ItemDropperItem<String>(value: '3', label: 'Cherry'),
                ];
                return SingleItemDropper<String>(
                  items: items,
                  typingMode: ItemDropperTypingMode.typing,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify "Cherry" now appears in filtered results
      expect(cherryPopupItem, findsOneWidget);
    });
  });

  group('SingleItemDropper - Edge Cases', () {
    testWidgets('should handle empty items list', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: [],
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should not crash
      expect(find.byType(SingleItemDropper<String>), findsOneWidget);
    });

    testWidgets('should handle null selectedItem', (WidgetTester tester) async {
      final items = [ItemDropperItem<String>(value: '1', label: 'Item 1')];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              selectedItem: null,
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should not crash
      expect(find.byType(SingleItemDropper<String>), findsOneWidget);
    });

    testWidgets('should handle group headers', (WidgetTester tester) async {
      final List<ItemDropperRow<String>> items = [
        ItemDropperGroupHeader(label: 'Group 1'),
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      // Tap to open dropdown
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      // Verify group header is displayed
      expect(find.text('Group 1'), findsOneWidget);
      expect(find.text('Item 1'), findsOneWidget);
      expect(find.text('Item 2'), findsOneWidget);
    });
  });

  group('SingleItemDropper - Keyboard Navigation', () {
    testWidgets('first ArrowDown highlights the first item', (tester) async {
      final items = [
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
        ItemDropperItem<String>(value: '2', label: 'Item 2'),
        ItemDropperItem<String>(value: '3', label: 'Item 3'),
      ];

      ItemDropperItem<String>? selectedItem;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleItemDropper<String>(
                  items: items,
                  typingMode: ItemDropperTypingMode.typing,
                  onChanged: (item) {
                    setState(() => selectedItem = item);
                  },
                  sizing: ItemDropperSizing(width: 300),
                );
              },
            ),
          ),
        ),
      );

      // Tap to focus and open overlay
      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Verify first item was selected
      expect(selectedItem?.value, equals('1'));
    });

    testWidgets('submit selects single selectable item without highlight', (
      WidgetTester tester,
    ) async {
      final List<ItemDropperRow<String>> items = [
        ItemDropperGroupHeader(label: 'Group'),
        ItemDropperItem<String>(value: '1', label: 'Item 1'),
      ];

      ItemDropperItem<String>? selectedItem;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleItemDropper<String>(
              items: items,
              typingMode: ItemDropperTypingMode.typing,
              onChanged: (item) => selectedItem = item,
              sizing: ItemDropperSizing(width: 300),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(SingleItemDropper<String>));
      await tester.pumpAndSettle();

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(selectedItem?.value, equals('1'));
    });
  });
}
