import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple');
const _items = [_apple, ItemDropperItem(value: 'b', label: 'Banana')];

void main() {
  for (final multi in [false, true]) {
    for (final disposeBeforeFrame in [false, true]) {
      testWidgets(
        'pending search activation is cancelled on close/dispose: multi=$multi dispose=$disposeBeforeFrame',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: multi
                    ? MultiItemDropper<String>(
                        items: _items,
                        typingMode: ItemDropperTypingMode.searchButton,
                        controller: controller,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 300),
                      )
                    : SingleItemDropper<String>(
                        items: _items,
                        typingMode: ItemDropperTypingMode.searchButton,
                        controller: controller,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 300),
                      ),
              ),
            ),
          );
          final node = tester
              .widget<TextField>(find.byType(TextField))
              .focusNode!;
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.keyboard_outlined),
              )
              .onPressed!();
          if (disposeBeforeFrame) {
            await tester.pumpWidget(const SizedBox.shrink());
          } else {
            controller.close();
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Banana'), findsNothing);
          if (!disposeBeforeFrame) {
            expect(node.hasFocus, isFalse);
            expect(
              tester.widget<TextField>(find.byType(TextField)).readOnly,
              isTrue,
            );
          }
        },
      );
    }
    for (final alreadyFocused in [false, true]) {
      testWidgets(
        'search activation preserves focus and selection: multi=$multi focused=$alreadyFocused',
        (tester) async {
          var changes = 0;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: multi
                    ? MultiItemDropper<String>(
                        items: _items,
                        selectedItems: const [_apple],
                        typingMode: ItemDropperTypingMode.searchButton,
                        onChanged: (_) => changes++,
                        sizing: ItemDropperSizing(width: 300),
                      )
                    : SingleItemDropper<String>(
                        items: _items,
                        selectedItem: _apple,
                        typingMode: ItemDropperTypingMode.searchButton,
                        onChanged: (_) => changes++,
                        sizing: ItemDropperSizing(width: 300),
                      ),
              ),
            ),
          );
          final input = find.byType(TextField);
          final original = tester.widget<TextField>(input);
          final node = original.focusNode!;
          if (alreadyFocused) {
            await tester.tap(input);
            await tester.pumpAndSettle();
            expect(node.hasFocus, isTrue);
          }
          // macOS keeps an input connection for read-only fields too.
          if (defaultTargetPlatform != TargetPlatform.macOS) {
            expect(tester.testTextInput.isVisible, isFalse);
          }
          final transitions = <bool>[];
          void observe() => transitions.add(node.hasFocus);
          node.addListener(observe);
          // Invoke activation without the button itself taking desktop focus.
          // This isolates the dropdown's own focus behavior.
          tester
              .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.keyboard_outlined),
              )
              .onPressed!();
          await tester.pumpAndSettle();
          final active = tester.widget<TextField>(input);
          expect(active.focusNode, same(node));
          expect(active.controller, same(original.controller));
          expect(node.hasFocus, isTrue);
          expect(active.readOnly, isFalse);
          expect(tester.testTextInput.isVisible, isTrue);
          if (alreadyFocused) expect(transitions, isEmpty);
          expect(changes, 0);
          expect(
            active.controller!.selection,
            TextSelection(
              baseOffset: 0,
              extentOffset: active.controller!.text.length,
            ),
          );
          expect(find.byKey(const ValueKey('follower_300.0')), findsOneWidget);
          await tester.enterText(input, 'Ban');
          await tester.pumpAndSettle();
          expect(find.text('Banana'), findsOneWidget);
          // Editing is provisional for single select; committed selection
          // changes only after the user chooses a result.
          expect(changes, 0);
          node.removeListener(observe);
        },
        variant: TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        }),
      );
    }
  }
}
