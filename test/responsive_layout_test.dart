import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/demos/enabled_dropdown_demo.dart';
import 'package:item_dropper_demo/demos/typography_demo.dart';
import 'package:item_dropper_demo/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final width in [360.0, 800.0]) {
    testWidgets(
      'tester remains usable in a $width-wide window and after resize',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('v$itemDropperVersion').hitTestable(), findsOneWidget);

        final fruit = find.descendant(
          of: find.byKey(const ValueKey('demo1')),
          matching: find.byType(SingleItemDropper<String>),
        );
        final fruitState = tester.state(fruit);
        final field = find.descendant(
          of: fruit,
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(CompositedTransformFollower),
            matching: find.text('Apple'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(field).controller!.text, 'Apple');

        final fontIncrease = find
            .descendant(
              of: find.byType(TypographyDemo),
              matching: find.byIcon(Icons.add),
            )
            .first;
        await tester.ensureVisible(fontIncrease);
        await tester.tap(fontIncrease);
        await tester.pumpAndSettle();
        final typography = find.descendant(
          of: find.byType(TypographyDemo),
          matching: find.byType(MultiItemDropper<String>),
        );
        final typographyState = tester.state(typography);
        expect(
          tester
              .widget<MultiItemDropper<String>>(typography)
              .style
              .fieldTextStyle!
              .fontSize,
          15,
        );

        final enableCheckbox = find.descendant(
          of: find.byType(EnabledDropdownDemo),
          matching: find.byType(Checkbox),
        );
        await tester.ensureVisible(enableCheckbox);
        await tester.tap(enableCheckbox);
        await tester.pumpAndSettle();
        expect(tester.widget<Checkbox>(enableCheckbox).value, isFalse);

        for (final size in [const Size(1800, 1000), Size(width, 700)]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpAndSettle();
          expect(tester.state(fruit), same(fruitState));
          expect(tester.widget<TextField>(field).controller!.text, 'Apple');
          expect(tester.state(typography), same(typographyState));
          expect(
            tester
                .widget<MultiItemDropper<String>>(typography)
                .style
                .fieldTextStyle!
                .fontSize,
            15,
          );
          expect(tester.widget<Checkbox>(enableCheckbox).value, isFalse);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
