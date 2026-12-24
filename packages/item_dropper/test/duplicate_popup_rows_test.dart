import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:material_ui/material_ui.dart';

const _header = ItemDropperGroupHeader(label: 'Fruit');
const _apple = ItemDropperItem(value: 'a', label: 'Apple');
const _rows = <ItemDropperRow<String>>[_header, _apple, _header, _apple];

Future<void> _openPopup(WidgetTester tester, {required bool multi}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: multi
            ? MultiItemDropper<String>(items: _rows, onChanged: (_) {})
            : SingleItemDropper<String>(items: _rows, onChanged: (_) {}),
      ),
    ),
  );
  await tester.tap(find.byType(TextField));
  await tester.pumpAndSettle();
  expect(find.text('Apple'), findsNWidgets(2));
}

Finder _row(Finder label) =>
    find.ancestor(of: label, matching: find.byType(InkWell)).first;

void _expectHighlight(WidgetTester tester, int occurrence) {
  final apples = find.text('Apple');
  final highlight = Theme.of(tester.element(apples.first)).hoverColor;
  for (var i = 0; i < 2; i++) {
    final background = find.descendant(
      of: _row(apples.at(i)),
      matching: find.byType(ColoredBox),
    );
    expect(
      tester.widget<ColoredBox>(background).color,
      i == occurrence ? highlight : Colors.transparent,
      reason: 'Apple occurrence $i',
    );
  }
}

void main() {
  for (final multi in [false, true]) {
    testWidgets('hover tracks each occurrence of one item: multi=$multi', (
      tester,
    ) async {
      await _openPopup(tester, multi: multi);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      for (final index in [0, 1]) {
        await mouse.moveTo(tester.getCenter(find.text('Apple').at(index)));
        await tester.pumpAndSettle();
        _expectHighlight(tester, index);
      }
    });

    testWidgets('arrows highlight repeated items separately: multi=$multi', (
      tester,
    ) async {
      await _openPopup(tester, multi: multi);
      for (final index in [0, 1]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        _expectHighlight(tester, index);
      }
    });

    testWidgets('only the repeated header has a separator: multi=$multi', (
      tester,
    ) async {
      await _openPopup(tester, multi: multi);
      final headers = find.text('Fruit');
      expect(headers, findsNWidgets(2));
      for (final index in [0, 1]) {
        expect(
          find.descendant(
            of: _row(headers.at(index)),
            matching: find.byType(Positioned),
          ),
          index == 0 ? findsNothing : findsOneWidget,
        );
      }
    });
  }
}
