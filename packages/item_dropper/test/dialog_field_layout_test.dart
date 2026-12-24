import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple');
const _banana = ItemDropperItem(value: 'b', label: 'Banana');

void main() {
  for (final multi in [false, true]) {
    for (final inRow in [false, true]) {
      testWidgets('explicit field in AlertDialog: multi=$multi row=$inRow', (
        tester,
      ) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        final changes = <ItemDropperItem<String>>[];
        final dropdown = multi
            ? MultiItemDropper<String>(
                items: const [_apple, _banana],
                selectedItems: const [_apple],
                controller: controller,
                typingMode: ItemDropperTypingMode.browse,
                onChanged: (items) => changes.addAll(items),
                sizing: ItemDropperSizing(width: 240),
              )
            : SingleItemDropper<String>(
                items: const [_apple, _banana],
                controller: controller,
                typingMode: ItemDropperTypingMode.browse,
                onChanged: (item) {
                  if (item != null) changes.add(item);
                },
                sizing: ItemDropperSizing(width: 240),
              );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Choose fruit'),
                      content: inRow
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('Fruit'),
                                const SizedBox(width: 8),
                                SizedBox(width: 270, child: dropdown),
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [dropdown],
                            ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  ),
                  child: const Text('Open dialog'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open dialog'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(AlertDialog)).height,
          greaterThan(100),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Banana'));
        await tester.pumpAndSettle();
        expect(changes.last, _banana);
        expect(tester.takeException(), isNull);
        // The modal barrier must not leave the app blocked after dismissal.
        controller.close();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Open dialog').hitTestable(), findsOneWidget);
      });
    }
  }
}
