import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  testWidgets('Escape restores the selected label after partial typing', (
    tester,
  ) async {
    const apple = ItemDropperItem(value: 'apple', label: 'Apple');
    final changes = <ItemDropperItem<String>?>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleItemDropper<String>(
            items: const [apple],
            selectedItem: apple,
            typingMode: ItemDropperTypingMode.typing,
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ap');
    await tester.pumpAndSettle();

    expect(changes, isEmpty);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Ap',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Apple',
    );
    expect(changes, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
