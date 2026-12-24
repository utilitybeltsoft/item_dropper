import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _rows = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
];
final _popup = find.byWidgetPredicate(
  (w) =>
      w is CompositedTransformFollower &&
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('follower_'),
);
Widget _field(bool multi, ItemDropperController controller, {Key? key}) =>
    Focus(
      canRequestFocus: false,
      skipTraversal: true,
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          final decoration = BoxDecoration(
            color: Colors.white,
            border: Border.all(color: focused ? Colors.blue : Colors.grey),
          );
          return multi
              ? MultiItemDropper<String>(
                  key: key,
                  items: _rows,
                  controller: controller,
                  typingMode: ItemDropperTypingMode.searchButton,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 240),
                  style: ItemDropperStyle(fieldDecoration: decoration),
                )
              : SingleItemDropper<String>(
                  key: key,
                  items: _rows,
                  controller: controller,
                  typingMode: ItemDropperTypingMode.searchButton,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 240),
                  style: ItemDropperStyle(fieldDecoration: decoration),
                );
        },
      ),
    );

void main() {
  for (final multi in [false, true]) {
    testWidgets(
      'dialog initial focus does not open a popup during animation: multi=$multi',
      (tester) async {
        final first = ItemDropperController();
        final second = ItemDropperController();
        addTearDown(first.dispose);
        addTearDown(second.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  child: const Text('Open dialog'),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Select existing transgene'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              const Text('Transgene'),
                              _field(
                                multi,
                                first,
                                key: const ValueKey('first'),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              const Text('Zygosity'),
                              _field(
                                multi,
                                second,
                                key: const ValueKey('second'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open dialog'));
        await tester.pump();
        final input = find.descendant(
          of: find.byKey(const ValueKey('second')),
          matching: find.byType(TextField),
        );
        tester.widget<TextField>(input).focusNode!.requestFocus();
        for (var frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(
            _popup,
            findsNothing,
            reason: 'Unrequested popup in opening frame $frame',
          );
          expect(tester.takeException(), isNull);
        }
        await tester.tap(input);
        await tester.pumpAndSettle();
        expect(_popup, findsOneWidget);
        second.close();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(_popup, findsNothing);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }),
    );

    testWidgets(
      'covered field cannot queue a popup that appears after cancel: multi=$multi',
      (tester) async {
        final background = ItemDropperController();
        addTearDown(background.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    _field(multi, background),
                    TextButton(
                      child: const Text('Open dialog'),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Dialog'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open dialog'));
        await tester.pumpAndSettle();
        // A delayed application command must not arm a hidden popup on the page.
        background.open();
        await tester.pumpAndSettle();
        expect(_popup, findsNothing);
        await tester.tap(find.text('Cancel'));
        for (var frame = 0; frame < 25; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(
            _popup,
            findsNothing,
            reason: 'Background popup after cancel frame $frame',
          );
          expect(tester.takeException(), isNull);
        }
        background.open();
        await tester.pumpAndSettle();
        expect(_popup, findsOneWidget);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }),
    );
  }
}
