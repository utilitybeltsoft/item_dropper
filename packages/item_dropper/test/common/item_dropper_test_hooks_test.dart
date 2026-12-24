import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  testWidgets('test hooks expose the manager used by the widget', (
    tester,
  ) async {
    KeyboardNavigationManager<String>? observedManager;
    var factoryCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleItemDropper<String>(
            items: const [
              ItemDropperItem(value: 'a', label: 'Apple'),
              ItemDropperItem(value: 'b', label: 'Banana'),
            ],
            onChanged: (_) {},
            testHooks: ItemDropperTestHooks<String>(
              keyboardNavigationFactory:
                  ({
                    required onRequestRebuild,
                    required onEscape,
                    required onOpenDropdown,
                  }) {
                    factoryCalls++;
                    return observedManager = KeyboardNavigationManager<String>(
                      onRequestRebuild: onRequestRebuild,
                      onEscape: onEscape,
                      onOpenDropdown: onOpenDropdown,
                    );
                  },
            ),
          ),
        ),
      ),
    );

    expect(factoryCalls, 1);
    expect(observedManager, isNotNull);

    await tester.tap(find.byType(SingleItemDropper<String>));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();

    expect(observedManager!.keyboardHighlightIndex, 0);
  });
}
