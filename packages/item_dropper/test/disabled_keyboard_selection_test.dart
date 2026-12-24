import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const disabled = ItemDropperItem(
  value: 'disabled',
  label: 'Unavailable',
  isEnabled: false,
);
const enabled = ItemDropperItem(value: 'enabled', label: 'Available');
const header = ItemDropperGroupHeader(label: 'Group');

void main() {
  for (final multi in [false, true]) {
    for (final scenario in [
      'disabled only',
      'one enabled',
      'arrows',
      'stale highlight',
    ]) {
      testWidgets('keyboard ignores disabled choices: multi=$multi $scenario', (
        tester,
      ) async {
        List<ItemDropperRow<String>> rows = scenario == 'disabled only'
            ? [disabled]
            : [header, disabled, enabled];
        final changes = <List<ItemDropperItem<String>>>[];
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  return multi
                      ? MultiItemDropper<String>(
                          items: rows,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: (items) => changes.add(List.of(items)),
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          items: rows,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: (item) =>
                              changes.add(item == null ? [] : [item]),
                          sizing: ItemDropperSizing(width: 300),
                        );
                },
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        if (scenario == 'arrows' || scenario == 'stale highlight') {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
          await tester.pumpAndSettle();
        }
        if (scenario == 'stale highlight') {
          rebuild(
            () => rows = [
              header,
              disabled,
              const ItemDropperItem(
                value: 'enabled',
                label: 'Available',
                isEnabled: false,
              ),
            ],
          );
          await tester.pumpAndSettle();
        }
        // Use the public field callback so submitting does not first blur and
        // validate text, independently of software-keyboard platform behavior.
        tester.widget<TextField>(find.byType(TextField)).onSubmitted!('');
        await tester.pumpAndSettle();
        expect(
          changes,
          scenario == 'disabled only' || scenario == 'stale highlight'
              ? isEmpty
              : [
                  [enabled],
                ],
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
