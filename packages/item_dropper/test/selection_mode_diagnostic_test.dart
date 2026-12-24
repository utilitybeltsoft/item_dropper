import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

import 'support/material_tooltip_finder.dart';

const apple = ItemDropperItem(value: 'a', label: 'Apple');
const banana = ItemDropperItem(value: 'b', label: 'Banana');

Future<void> captureWarnings(Future<void> Function(List<String>) body) async {
  final warnings = <String>[];
  final original = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    if (message?.startsWith('item_dropper: Parent selection update ignored') ??
        false) {
      warnings.add(message!);
    } else {
      original(message, wrapWidth: wrapWidth);
    }
  };
  try {
    await body(warnings);
  } finally {
    debugPrint = original;
  }
}

void main() {
  for (final multi in [false, true]) {
    testWidgets(
      'ignored parent updates warn once, including in-place edits: multi=$multi',
      (tester) => captureWarnings((warnings) async {
        var controlled = false;
        final selected = [apple];
        var callbacks = 0;
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  return multi
                      ? MultiItemDropper<String>(
                          items: const [apple, banana],
                          selectedItems: selected,
                          isSelectionControlled: controlled,
                          onChanged: (_) => callbacks++,
                        )
                      : SingleItemDropper<String>(
                          items: const [apple, banana],
                          selectedItem: selected.firstOrNull,
                          isSelectionControlled: controlled,
                          onChanged: (_) => callbacks++,
                        );
                },
              ),
            ),
          ),
        );
        rebuild(() {});
        await tester.pumpAndSettle();
        expect(warnings, isEmpty);
        rebuild(() {
          selected
            ..clear()
            ..add(banana);
        });
        await tester.pumpAndSettle();
        expect(warnings, hasLength(1));
        expect(warnings.single, contains('isSelectionControlled: true'));
        if (multi) {
          expect(byMaterialTooltip('Remove Apple'), findsOneWidget);
        } else {
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'Apple',
          );
        }
        rebuild(selected.clear);
        await tester.pumpAndSettle();
        expect(warnings, hasLength(1));
        rebuild(() {
          controlled = true;
          selected.add(banana);
        });
        await tester.pumpAndSettle();
        expect(warnings, hasLength(1));
        if (multi) {
          expect(byMaterialTooltip('Remove Banana'), findsOneWidget);
        } else {
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'Banana',
          );
        }
        expect(callbacks, 0);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }),
    );

    testWidgets(
      'echoing a user selection does not warn: multi=$multi',
      (tester) => captureWarnings((warnings) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        var selected = <ItemDropperItem<String>>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) => multi
                    ? MultiItemDropper<String>(
                        items: const [apple, banana],
                        selectedItems: selected,
                        controller: controller,
                        onChanged: (items) => setState(() => selected = items),
                      )
                    : SingleItemDropper<String>(
                        items: const [apple, banana],
                        selectedItem: selected.firstOrNull,
                        controller: controller,
                        onChanged: (item) => setState(() => selected = [?item]),
                      ),
              ),
            ),
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Banana').last);
        await tester.pumpAndSettle();
        controller.close();
        await tester.pumpAndSettle();
        expect(selected, [banana]);
        expect(warnings, isEmpty);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }),
    );
  }
}
