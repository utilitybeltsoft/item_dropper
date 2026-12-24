import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  final items = List.generate(
    20,
    (i) => ItemDropperItem<int>(value: i, label: 'Row $i'),
  );
  final popupList = find.descendant(
    of: find.byType(CompositedTransformFollower),
    matching: find.byType(ListView),
  );
  for (final explicit in [false, true]) {
    final height = explicit ? 64.0 : 76.0;
    final itemHeight = explicit ? height : null;
    const style = TextStyle(fontSize: 40, height: 1.5);
    for (final multi in [false, true]) {
      testWidgets(
        'keyboard scroll uses rendered height: explicit=$explicit multi=$multi',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: multi
                    ? MultiItemDropper<int>(
                        items: items,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(
                          width: 400,
                          maxDropdownHeight: height * 3,
                          itemHeight: itemHeight,
                        ),
                        style: ItemDropperStyle(popupTextStyle: style),
                      )
                    : SingleItemDropper<int>(
                        items: items,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(
                          width: 400,
                          maxDropdownHeight: height * 3,
                          itemHeight: itemHeight,
                        ),
                        style: ItemDropperStyle(popupTextStyle: style),
                      ),
              ),
            ),
          );
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          final list = tester.widget<ListView>(popupList);
          final rowHeight = list.itemExtent!;
          final controller = list.controller!;
          // Seven presses highlight rows 0 through 6.
          for (var i = 0; i < 7; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
            await tester.pumpAndSettle();
          }
          expect(
            controller.offset,
            closeTo(
              7 * rowHeight - controller.position.viewportDimension,
              0.01,
            ),
          );
          for (var i = 0; i < 4; i++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
            await tester.pumpAndSettle();
          }
          expect(controller.offset, closeTo(2 * rowHeight, 0.01));
        },
      );
    }

    testWidgets(
      'single centers selected row using rendered height: explicit=$explicit',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleItemDropper<int>(
                items: items,
                selectedItem: items[8],
                onChanged: (_) {},
                sizing: ItemDropperSizing(
                  width: 400,
                  maxDropdownHeight: height * 3,
                  itemHeight: itemHeight,
                ),
                style: ItemDropperStyle(popupTextStyle: style),
              ),
            ),
          ),
        );
        final field = tester.widget<TextField>(find.byType(TextField));
        field.controller!.selection = const TextSelection.collapsed(offset: 0);
        field.focusNode!.requestFocus();
        await tester.pumpAndSettle();
        final list = tester.widget<ListView>(popupList);
        final rowHeight = list.itemExtent!;
        final controller = list.controller!;
        expect(
          controller.offset,
          closeTo(
            8 * rowHeight -
                controller.position.viewportDimension / 2 +
                rowHeight / 2,
            0.01,
          ),
        );
      },
    );

    testWidgets(
      'single starts a custom result list at the top: explicit=$explicit',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleItemDropper<int>(
                items: items,
                typingMode: ItemDropperTypingMode.typing,
                onChanged: (_) {},
                search: ItemDropperSearch<int>(filter: (_, _) => true),
                sizing: ItemDropperSizing(
                  width: 400,
                  maxDropdownHeight: height * 3,
                  itemHeight: itemHeight,
                ),
                style: ItemDropperStyle(popupTextStyle: style),
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'Row 8');
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
        final controller = tester.widget<ListView>(popupList).controller!;
        expect(controller.offset, 0);
      },
    );
  }
}
