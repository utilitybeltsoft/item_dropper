import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _border = BoxDecoration(border: Border.fromBorderSide(BorderSide()));
const _items = [
  ItemDropperItem(value: 1, label: 'One'),
  ItemDropperItem(value: 2, label: 'Two'),
];

Future<void> _pumpField(
  WidgetTester tester, {
  bool multi = false,
  bool material3 = true,
  bool selected = false,
  bool search = false,
  TextStyle? style,
  double scale = 1,
  double width = 320,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(useMaterial3: material3),
      home: Scaffold(
        body: Center(
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: multi
                ? MultiItemDropper<int>(
                    items: _items,
                    onChanged: (_) {},
                    selectedItems: selected ? [_items.first] : const [],
                    hintText: 'Select a number...',
                    typingMode: search
                        ? ItemDropperTypingMode.searchButton
                        : ItemDropperTypingMode.browse,
                    sizing: ItemDropperSizing(width: width),
                    style: ItemDropperStyle(
                      fieldDecoration: _border,
                      fieldTextStyle: style,
                    ),
                  )
                : SingleItemDropper<int>(
                    items: _items,
                    onChanged: (_) {},
                    selectedItem: selected ? _items.first : null,
                    hintText: 'Select a number...',
                    typingMode: search
                        ? ItemDropperTypingMode.searchButton
                        : ItemDropperTypingMode.browse,
                    sizing: ItemDropperSizing(width: width),
                    style: ItemDropperStyle(
                      fieldDecoration: _border,
                      fieldTextStyle: style,
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Rect _fieldRect(WidgetTester tester) => tester.getRect(
  find.byWidgetPredicate((w) => w is Container && w.decoration == _border),
);

void _expectChipGutter(WidgetTester tester) {
  final color = Theme.of(tester.element(find.byType(TextField)))
      .colorScheme
      .primaryContainer;
  final chip = find.byWidgetPredicate(
    (widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration! as BoxDecoration).color == color,
  );
  final rect = tester.getRect(chip);
  final field = _fieldRect(tester);
  expect(
    rect.top - field.top,
    greaterThanOrEqualTo(5),
    reason: 'Leave four pixels between chip background and field border.',
  );
  expect(field.bottom - rect.bottom, greaterThanOrEqualTo(5));
}

void _expectCentered(WidgetTester tester, {bool selected = false}) {
  final field = _fieldRect(tester);
  final text = selected
      ? tester.getRect(find.byType(EditableText))
      : tester.getRect(find.text('Select a number...'));
  expect(
    text.center.dy,
    closeTo(field.center.dy, 1),
    reason: 'The text line must be vertically centered in the visible field.',
  );
  for (final icon in [
    Icons.clear,
    Icons.arrow_drop_down,
    Icons.keyboard_outlined,
  ]) {
    final finder = find.byIcon(icon);
    if (finder.evaluate().isNotEmpty) {
      expect(
        tester.getRect(finder).center.dy,
        closeTo(field.center.dy, 1),
        reason: '$icon must be centered with the text and field.',
      );
    }
  }
}

void main() {
  for (final material3 in [false, true]) {
    for (final selected in [false, true]) {
      for (final fontSize in [14.0, 48.0]) {
        testWidgets(
          'single and multi leave room around text: M3=$material3 selected=$selected font=$fontSize',
          (tester) async {
            double? multiHeight;
            for (final multi in [true, false]) {
              await _pumpField(
                tester,
                multi: multi,
                material3: material3,
                selected: selected,
                style: TextStyle(fontSize: fontSize),
                width: 600,
              );
              final field = _fieldRect(tester);
              expect(
                tester
                    .widget<EditableText>(find.byType(EditableText))
                    .style
                    .fontSize,
                fontSize,
              );
              final text = tester.getRect(find.byType(EditableText));
              expect(text.top - field.top, greaterThanOrEqualTo(9));
              expect(field.bottom - text.bottom, greaterThanOrEqualTo(9));
              _expectCentered(tester, selected: selected);
              if (multi) {
                multiHeight = field.height;
                if (selected) {
                  _expectChipGutter(tester);
                  expect(
                    tester.widget<Text>(find.text('One')).style!.fontSize,
                    fontSize,
                  );
                  final chipText = tester.getRect(find.text('One'));
                  expect(chipText.top - field.top, greaterThanOrEqualTo(9));
                  expect(
                    field.bottom - chipText.bottom,
                    greaterThanOrEqualTo(9),
                  );
                }
              } else {
                expect(
                  field.height + (selected ? 8 * fontSize / 14 : 0),
                  closeTo(multiHeight!, 1),
                );
              }
              expect(tester.takeException(), isNull);
            }
          },
        );
      }
    }
  }
  for (final multi in [false, true]) {
    for (final fontSize in [10.0, 24.0]) {
      testWidgets('explicit font stays centered: multi=$multi font=$fontSize', (
        tester,
      ) async {
        await _pumpField(
          tester,
          multi: multi,
          style: TextStyle(fontSize: fontSize),
        );
        _expectCentered(tester);
        expect(
          tester.widget<TextField>(find.byType(TextField)).style!.fontSize,
          fontSize,
        );
      });
    }
    testWidgets('scaled text and controls stay centered: multi=$multi', (
      tester,
    ) async {
      await _pumpField(tester, multi: multi, scale: 3);
      _expectCentered(tester);
      final editable = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      expect(
        editable.size.height,
        greaterThanOrEqualTo(editable.preferredLineHeight),
      );
      expect(tester.takeException(), isNull);
    });
    for (final material3 in [false, true]) {
      testWidgets(
        'default typography and alignment: multi=$multi M3=$material3',
        (tester) async {
          await _pumpField(tester, multi: multi, material3: material3);
          final font = tester
              .widget<TextField>(find.byType(TextField))
              .style!
              .fontSize!;
          expect(font, 14, reason: 'Default field text must remain readable.');
          expect(
            _fieldRect(tester).height,
            50,
            reason: 'Standard content is 48 pixels plus the two border pixels.',
          );
          expect(
            font / _fieldRect(tester).height,
            inInclusiveRange(.20, .40),
            reason: 'Default font/field-height ratio changed: check for tiny text or an oversized field.',
          );
          _expectCentered(tester);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  for (final multi in [false, true]) {
    for (final selected in [false, true]) {
      for (final search in [false, true]) {
        testWidgets(
          'font-sized rows remain independent of chip gutters: multi=$multi selected=$selected search=$search',
          (tester) async {
            await _pumpField(
              tester,
              multi: multi,
              selected: selected,
              search: search,
              width: 520,
            );
            expect(_fieldRect(tester).height, multi && selected ? 58 : 50);
            _expectCentered(tester, selected: selected && !multi);
            if (multi && selected) {
              _expectChipGutter(tester);
              expect(
                tester.getRect(find.text('One')).center.dy,
                closeTo(_fieldRect(tester).center.dy, 1),
              );
            }
            await tester.tap(find.byIcon(Icons.arrow_drop_down));
            await tester.pumpAndSettle();
            final list = find.descendant(
              of: find.byType(CompositedTransformFollower),
              matching: find.byType(ListView),
            );
            expect(tester.widget<ListView>(list).itemExtent, 50);
            final row = find
                .descendant(
                  of: find.byType(CompositedTransformFollower),
                  matching: find.widgetWithText(
                    InkWell,
                    multi && selected ? 'Two' : 'One',
                  ),
                )
                .first;
            expect(tester.getSize(row).height, 50);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
  for (final selected in [false, true]) {
    testWidgets('single large text stays centered: selected=$selected', (
      tester,
    ) async {
      await _pumpField(tester, selected: selected, scale: 2, search: true);
      _expectCentered(tester, selected: selected);
      final editable = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      expect(
        editable.size.height,
        greaterThanOrEqualTo(editable.preferredLineHeight),
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('color-only style keeps readable default typography', (
    tester,
  ) async {
    await _pumpField(tester, style: const TextStyle(color: Colors.red));
    final style = tester.widget<EditableText>(find.byType(EditableText)).style;
    expect(style.fontSize, 14);
    expect(style.color, Colors.red);
  });
}
