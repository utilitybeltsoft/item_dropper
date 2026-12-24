import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  for (final controlled in [false, true]) {
    testWidgets(
      'filtered number survives pointer-down until selection: controlled=$controlled',
      (tester) async {
        final items = List.generate(
          50,
          (index) =>
              ItemDropperItem(value: index + 1, label: 'Number ${index + 1}'),
        );
        final changes = <ItemDropperItem<int>?>[];
        ItemDropperItem<int>? selection;
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        });
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) => SingleItemDropper<int>(
                  items: items,
                  selectedItem: selection,
                  isSelectionControlled: controlled,
                  onChanged: (item) {
                    changes.add(item);
                    setState(() => selection = item);
                  },
                  typingMode: ItemDropperTypingMode.typing,
                  sizing: const ItemDropperSizing(width: 300),
                ),
              ),
            ),
          ),
        );
        final field = find.byType(TextField);
        final popup = find.byKey(const ValueKey('follower_300.0'));
        for (final value in [10, 20]) {
          await tester.tap(field);
          await tester.enterText(field, 'Number $value');
          await tester.pumpAndSettle();
          final choice = find.descendant(
            of: popup,
            matching: find.text('Number $value'),
          );
          expect(choice, findsOneWidget);
          final before = changes.length;
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.down(tester.getCenter(choice));
          try {
            // A real click can span frames. Filtering must not reset on pointer-down.
            await tester.pump();
            expect(changes.length, before);
            expect(
              find.descendant(of: popup, matching: find.text('Number 1')),
              findsNothing,
            );
            expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
          } finally {
            await mouse.up();
            await mouse.removePointer();
          }
          await tester.pumpAndSettle();
          expect(changes.last, same(items[value - 1]));
          expect(changes.length, before + 1);
          expect(
            tester.widget<TextField>(field).controller!.text,
            'Number $value',
          );
        }
      },
      variant: TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.android,
      }),
    );
  }
}
