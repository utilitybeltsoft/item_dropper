import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 1, label: 'One'),
  ItemDropperItem(value: 2, label: 'Two'),
];
const _border = BoxDecoration(border: Border.fromBorderSide(BorderSide()));

Widget _demo(
  bool multi,
  double fieldFont,
  double popupFont, {
  double? itemHeight,
}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: multi
          ? MultiItemDropper<int>(
              items: _items,
              onChanged: (_) {},
              sizing: ItemDropperSizing(
                width: 500,
                itemHeight: itemHeight,
                maxDropdownHeight: 400,
              ),
              style: ItemDropperStyle(
                fieldDecoration: _border,
                fieldTextStyle: TextStyle(fontSize: fieldFont),
                popupTextStyle: TextStyle(fontSize: popupFont),
              ),
            )
          : SingleItemDropper<int>(
              items: _items,
              onChanged: (_) {},
              sizing: ItemDropperSizing(
                width: 500,
                itemHeight: itemHeight,
                maxDropdownHeight: 400,
              ),
              style: ItemDropperStyle(
                fieldDecoration: _border,
                fieldTextStyle: TextStyle(fontSize: fieldFont),
                popupTextStyle: TextStyle(fontSize: popupFont),
              ),
            ),
    ),
  ),
);

Finder get _field =>
    find.byWidgetPredicate((w) => w is Container && w.decoration == _border);
Finder get _list => find.descendant(
  of: find.byType(CompositedTransformFollower),
  matching: find.byType(ListView),
);
double _expected(double font) => 48 * font / 14 + 2;

void main() {
  for (final multi in [false, true]) {
    testWidgets('field and rows grow on each font step: multi=$multi', (
      tester,
    ) async {
      double previous = 0;
      for (final font in [8.0, 14.0, 16.0, 22.0, 28.0, 48.0]) {
        await tester.pumpWidget(_demo(multi, font, font));
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).width, 500);
        final height = tester.getSize(_field).height;
        expect(height, closeTo(_expected(font), .01));
        expect(
          height,
          greaterThan(previous),
          reason: 'Increasing the font must increase field height.',
        );
        previous = height;
        if (_list.evaluate().isEmpty) {
          await tester.tap(find.byIcon(Icons.arrow_drop_down));
          await tester.pumpAndSettle();
        }
        expect(
          tester.widget<ListView>(_list).itemExtent,
          closeTo(_expected(font), .01),
        );
        final row = find
            .descendant(
              of: _list,
              matching: find.widgetWithText(InkWell, 'One'),
            )
            .first;
        expect(tester.getSize(row).height, closeTo(_expected(font), .01));
        expect(tester.widget<Text>(find.text('One')).style!.fontSize, font);
        expect(tester.takeException(), isNull);
      }
    });
    testWidgets('popup height follows popup font independently: multi=$multi', (
      tester,
    ) async {
      await tester.pumpWidget(_demo(multi, 14, 14));
      await tester.tap(find.byIcon(Icons.arrow_drop_down));
      await tester.pumpAndSettle();
      final field = tester.getSize(_field).height;
      final focus = tester.widget<TextField>(find.byType(TextField)).focusNode;
      for (final popupFont in [16.0, 22.0, 28.0, 48.0, 14.0]) {
        await tester.pumpWidget(_demo(multi, 14, popupFont));
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).height, field);
        expect(
          tester.widget<ListView>(_list).itemExtent,
          closeTo(_expected(popupFont), .01),
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).focusNode,
          same(focus),
        );
      }
    });
    testWidgets(
      'field font does not resize a separately styled popup: multi=$multi',
      (tester) async {
        await tester.pumpWidget(_demo(multi, 14, 22));
        await tester.tap(find.byIcon(Icons.arrow_drop_down));
        await tester.pumpAndSettle();
        for (final fieldFont in [16.0, 22.0, 28.0, 14.0]) {
          await tester.pumpWidget(_demo(multi, fieldFont, 22));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(_field).height,
            closeTo(_expected(fieldFont), .01),
          );
          expect(
            tester.widget<ListView>(_list).itemExtent,
            closeTo(_expected(22), .01),
          );
        }
      },
    );
    testWidgets('field font does not override popup font: multi=$multi', (
      tester,
    ) async {
      for (final font in [14.0, 28.0, 48.0]) {
        await tester.pumpWidget(_demo(multi, font, 28));
        await tester.pumpAndSettle();
        if (_list.evaluate().isEmpty) {
          await tester.tap(find.byIcon(Icons.arrow_drop_down));
          await tester.pumpAndSettle();
        }
        expect(
          tester.widget<ListView>(_list).itemExtent,
          closeTo(_expected(28), .01),
        );
      }
    });
    testWidgets(
      'large automatic field popup attaches outside field: multi=$multi',
      (tester) async {
        await tester.pumpWidget(_demo(multi, 48, 14));
        await tester.tap(find.byIcon(Icons.arrow_drop_down));
        await tester.pumpAndSettle();
        final field = tester.getRect(_field);
        final popup = tester.getRect(_list);
        expect(popup.top, greaterThanOrEqualTo(field.bottom));
        expect(popup.top - field.bottom, lessThanOrEqualTo(10));
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'explicit row height overrides popup typography: multi=$multi',
      (tester) async {
        for (final font in [14.0, 28.0, 48.0]) {
          await tester.pumpWidget(_demo(multi, font, font, itemHeight: 37));
          await tester.pumpAndSettle();
          expect(tester.getSize(_field).height, closeTo(_expected(font), .01));
          if (_list.evaluate().isEmpty) {
            await tester.tap(find.byIcon(Icons.arrow_drop_down));
            await tester.pumpAndSettle();
          }
          expect(tester.widget<ListView>(_list).itemExtent, 37);
        }
      },
    );
  }
}
