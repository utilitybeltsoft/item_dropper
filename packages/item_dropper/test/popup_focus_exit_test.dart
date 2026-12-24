import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:material_ui/material_ui.dart';

const _items = [ItemDropperItem(value: 'a', label: 'Apple')];

Future<FocusNode> _openDropdown(
  WidgetTester tester, {
  required bool multi,
  bool suffix = true,
  ItemDropperTypingMode mode = ItemDropperTypingMode.typing,
}) async {
  final next = FocusNode();
  addTearDown(next.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            if (multi)
              MultiItemDropper<String>(
                items: _items,
                typingMode: mode,
                showClearButton: suffix,
                showDropdownPositionIcon: suffix,
                onChanged: (_) {},
              )
            else
              SingleItemDropper<String>(
                items: _items,
                typingMode: mode,
                showClearButton: suffix,
                showDropdownPositionIcon: suffix,
                onChanged: (_) {},
              ),
            TextField(focusNode: next),
          ],
        ),
      ),
    ),
  );
  await tester.tap(find.byType(TextField).first);
  await tester.pumpAndSettle();
  expect(find.text('Apple'), findsOneWidget);
  return next;
}

void main() {
  for (final multi in [false, true]) {
    testWidgets('Tab exits a dropdown without suffix icons: multi=$multi', (
      tester,
    ) async {
      final next = await _openDropdown(tester, multi: multi, suffix: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(next.hasPrimaryFocus, isTrue);
      expect(find.text('Apple'), findsNothing);
    });

    testWidgets('external focus ends temporary search: multi=$multi', (
      tester,
    ) async {
      final next = await _openDropdown(
        tester,
        multi: multi,
        mode: ItemDropperTypingMode.searchButton,
      );
      final field = find.byType(TextField).first;
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).readOnly, isFalse);
      expect(find.text('Apple'), findsOneWidget);

      next.requestFocus();
      await tester.pumpAndSettle();
      expect(next.hasPrimaryFocus, isTrue);
      expect(find.text('Apple'), findsNothing);
      expect(tester.widget<TextField>(field).readOnly, isTrue);
    });

    testWidgets(
      'only leaving the suffix buttons closes the popup: multi=$multi',
      (tester) async {
        final next = await _openDropdown(tester, multi: multi);
        Future<void> tab() async {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
        }

        await tab(); // Clear
        await tab(); // Arrow
        expect(find.text('Apple'), findsOneWidget);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tab(); // Back to clear
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        expect(find.text('Apple'), findsOneWidget);
        await tab(); // Arrow
        await tab(); // Next field
        expect(next.hasPrimaryFocus, isTrue);
        expect(find.text('Apple'), findsNothing);
      },
    );
  }

  testWidgets('a mouse click on the multi-select arrow closes once', (
    tester,
  ) async {
    await _openDropdown(tester, multi: true);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.down(tester.getCenter(find.byIcon(Icons.arrow_drop_up)));
    await tester.pumpAndSettle();
    await mouse.up();
    await mouse.removePointer();
    await tester.pumpAndSettle();
    expect(find.text('Apple'), findsNothing);
  });
}
