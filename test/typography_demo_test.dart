import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/demos/typography_demo.dart';

void main() {
  for (final selected in [false, true]) {
    testWidgets(
      'font preview grows and shrinks field and rows: selected=$selected',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(900, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: TypographyDemo())),
        );
        final dropdown = find.byType(MultiItemDropper<String>);
        final originalState = tester.state(dropdown);
        final field = find.descendant(
          of: dropdown,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).gradient != null,
          ),
        );
        Future<void> closePopup() async {
          await tester.tap(find.byIcon(Icons.arrow_drop_up));
          await tester.pumpAndSettle();
        }

        if (selected) {
          await tester.tap(find.byIcon(Icons.arrow_drop_down));
          await tester.pumpAndSettle();
          await tester.tap(find.text('y'));
          await tester.pumpAndSettle();
          await closePopup();
        }
        expect(tester.getSize(field).height, selected ? 58 : 50);
        final explanation = tester
            .widget<Text>(
              find.byKey(const ValueKey('typographyHeightExplanation')),
            )
            .data!;
        expect(explanation, contains('48-pixel controls'));
        expect(explanation, contains('itemHeight'));

        Future<void> expectRows(double fontSize) async {
          final fieldRect = tester.getRect(field);
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .style
                .fontSize,
            fontSize,
          );
          expect(
            tester.getRect(find.byType(EditableText)).center.dy,
            closeTo(fieldRect.center.dy, 1),
          );
          for (final icon in [Icons.clear, Icons.arrow_drop_down]) {
            expect(
              tester.getRect(find.byIcon(icon)).center.dy,
              closeTo(fieldRect.center.dy, 1),
            );
          }
          final editor = tester
              .state<EditableTextState>(find.byType(EditableText))
              .renderEditable;
          final textRect = tester.getRect(find.byType(EditableText));
          expect(
            textRect.top - fieldRect.top,
            greaterThanOrEqualTo(8 * fontSize / 14 + 1 - .01),
            reason:
                'Keep eight pixels of padding plus the border above the text.',
          );
          expect(
            fieldRect.bottom - textRect.bottom,
            greaterThanOrEqualTo(8 * fontSize / 14 + 1 - .01),
            reason: 'Large fonts still need padding below the text.',
          );
          if (selected) {
            expect(
              tester.widget<Text>(find.text('y')).style!.fontSize,
              fontSize,
            );
            final color = Theme.of(
              tester.element(field),
            ).colorScheme.primaryContainer;
            final chip = find.descendant(
              of: dropdown,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Container &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration! as BoxDecoration).color == color,
              ),
            );
            final chipRect = tester.getRect(chip);
            expect(
              chipRect.top - fieldRect.top,
              greaterThanOrEqualTo(4 * fontSize / 14 + 1 - .01),
            );
            expect(
              fieldRect.bottom - chipRect.bottom,
              greaterThanOrEqualTo(4 * fontSize / 14 + 1 - .01),
            );
            final chipText = tester.getRect(find.text('y'));
            expect(
              chipText.top - fieldRect.top,
              greaterThanOrEqualTo(8 * fontSize / 14 + 1 - .01),
            );
            expect(
              fieldRect.bottom - chipText.bottom,
              greaterThanOrEqualTo(8 * fontSize / 14 + 1 - .01),
            );
          }
          expect(
            editor.size.height,
            greaterThanOrEqualTo(editor.preferredLineHeight),
          );
          await tester.tap(find.byIcon(Icons.arrow_drop_down));
          await tester.pumpAndSettle();
          final popup = find.byType(CompositedTransformFollower);
          final list = find.descendant(
            of: popup,
            matching: find.byType(ListView),
          );
          expect(
            tester.widget<ListView>(list).itemExtent,
            closeTo(48 * fontSize / 14 + 2, .01),
          );
          final row = find
              .descendant(
                of: popup,
                matching: find.widgetWithText(InkWell, selected ? 'j' : 'y'),
              )
              .first;
          expect(
            tester.getSize(row).height,
            closeTo(48 * fontSize / 14 + 2, .01),
          );
          final label = find.descendant(of: row, matching: find.byType(Text));
          expect(tester.widget<Text>(label).style!.fontSize, fontSize);
          await closePopup();
        }

        // Smaller fonts shrink; each automatic height follows its own font.
        for (var i = 0; i < 8; i++) {
          await tester.tap(find.byIcon(Icons.remove).first);
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<MultiItemDropper<String>>(dropdown)
              .style
              .fieldTextStyle!
              .fontSize,
          8,
        );
        expect(
          tester.getSize(field).height,
          closeTo((selected ? 56 : 48) * 8 / 14 + 2, .01),
        );
        await expectRows(8);

        await tester.tap(find.byKey(const ValueKey('fieldFontLargePreset')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<MultiItemDropper<String>>(dropdown)
              .style
              .fieldTextStyle!
              .fontSize,
          48,
        );
        expect(
          tester.getSize(field).height,
          closeTo((selected ? 56 : 48) * 48 / 14 + 2, .01),
        );
        await expectRows(48);
        await tester.tap(find.byIcon(Icons.add).first);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<MultiItemDropper<String>>(dropdown)
              .style
              .fieldTextStyle!
              .fontSize,
          48,
        );

        await tester.tap(find.byKey(const ValueKey('fieldFontDefaultPreset')));
        await tester.pumpAndSettle();
        expect(tester.getSize(field).height, selected ? 58 : 50);
        await expectRows(14);
        expect(tester.state(dropdown), same(originalState));
        expect(
          tester.widget<MultiItemDropper<String>>(dropdown).selectedItems,
          hasLength(selected ? 1 : 0),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('explicit popup font control reaches the larger limit', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TypographyDemo())),
    );
    await tester.tap(find.byKey(const ValueKey('overrideItemFontSize')));
    for (var i = 0; i < 40; i++) {
      await tester.tap(find.byIcon(Icons.add).last);
      await tester.pump();
    }
    final dropdown = tester.widget<MultiItemDropper<String>>(
      find.byType(MultiItemDropper<String>),
    );
    expect(dropdown.style.popupTextStyle!.fontSize, 48);
    expect(dropdown.style.fieldTextStyle!.fontSize, 14);
    expect(tester.takeException(), isNull);
  });
  testWidgets('popup font follows field until explicitly overridden', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(700, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TypographyDemo())),
    );
    MultiItemDropper<String> dropdown() =>
        tester.widget(find.byType(MultiItemDropper<String>));
    expect(dropdown().style.fieldTextStyle!.fontSize, 14);
    expect(dropdown().style.popupTextStyle, isNull);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(dropdown().style.fieldTextStyle!.fontSize, 15);
    expect(dropdown().style.popupTextStyle, isNull);
    await tester.tap(find.byKey(const ValueKey('overrideItemFontSize')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.pumpAndSettle();
    expect(dropdown().style.popupTextStyle!.fontSize, 13);
    expect(dropdown().style.fieldTextStyle!.fontSize, 15);
    await tester.tap(find.byKey(const ValueKey('overrideItemFontSize')));
    await tester.pumpAndSettle();
    expect(dropdown().style.popupTextStyle, isNull);
    expect(tester.takeException(), isNull);
  });
}
