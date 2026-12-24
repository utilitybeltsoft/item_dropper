import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/main.dart';
import 'package:item_dropper_demo/option_picker.dart';

Finder get preview => find.byWidgetPredicate(
  (widget) =>
      widget is MultiItemDropper<String> &&
      widget.selectedChipDecoration != null,
);

Future<void> pumpTester(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(2400, 2500));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const MaterialApp(home: DropdownTestPage()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'color option lists preserve choices and update the matching preview setting',
    (tester) async {
      await pumpTester(tester);
      final options = <String, List<Color>>{
        'fieldBorderColor': [
          Colors.grey,
          Colors.blue,
          Colors.green,
          Colors.red,
          Colors.orange,
        ],
        'fieldBackgroundColor': [
          Colors.white,
          Colors.grey.shade100,
          Colors.blue.shade50,
          Colors.green.shade50,
          Colors.amber.shade50,
        ],
        'chipBackgroundColor': [
          Colors.blue,
          Colors.green,
          Colors.purple,
          Colors.orange,
          Colors.teal,
        ],
        'chipTextColor': [
          Colors.white,
          Colors.black,
          Colors.blue.shade900,
          Colors.green.shade900,
        ],
      };
      final expected = <String, Color>{
        'fieldBorderColor': Colors.grey,
        'fieldBackgroundColor': Colors.white,
        'chipBackgroundColor': Colors.blue,
        'chipTextColor': Colors.white,
      };
      for (final entry in options.entries) {
        final picker = find.byKey(ValueKey('${entry.key}Picker'));
        expect(tester.widget<OptionPicker<Color>>(picker).options, entry.value);
        for (final color in entry.value) {
          final choice = find.descendant(
            of: picker,
            matching: find.byKey(ValueKey<Color>(color)),
          );
          await tester.ensureVisible(choice);
          await tester.tap(choice);
          await tester.pumpAndSettle();
          expected[entry.key] = color;
          final dropdown = tester.widget<MultiItemDropper<String>>(preview);
          expect(
            (dropdown.style.fieldDecoration!.border! as Border).top.color,
            expected['fieldBorderColor'],
          );
          expect(
            dropdown.style.fieldDecoration!.color,
            expected['fieldBackgroundColor'],
          );
          expect(
            dropdown.selectedChipDecoration!.color,
            expected['chipBackgroundColor'],
          );
          expect(
            dropdown.style.fieldTextStyle!.color,
            expected['chipTextColor'],
          );
          expect(tester.widget<OptionPicker<Color>>(picker).value, color);
          final swatch = tester.widget<Container>(
            find.descendant(of: choice, matching: find.byType(Container)),
          );
          expect(
            ((swatch.decoration! as BoxDecoration).border! as Border).top.width,
            3,
          );
        }
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('font option lists update field and item fonts independently', (
    tester,
  ) async {
    await pumpTester(tester);
    String? expectedFieldFont;
    String? expectedItemFont;
    for (final setting in ['fieldFontFamily', 'itemFontFamily']) {
      final picker = find.byKey(ValueKey('${setting}Picker'));
      expect(tester.widget<OptionPicker<String>>(picker).options, [
        'Default',
        'Courier',
        'Times',
      ]);
      for (final font in ['Courier', 'Times', 'Default']) {
        final choice = find.descendant(
          of: picker,
          matching: find.byKey(ValueKey(font)),
        );
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        if (setting == 'fieldFontFamily') {
          expectedFieldFont = font == 'Default' ? null : font;
        } else {
          expectedItemFont = font == 'Default' ? null : font;
        }
        final dropdown = tester.widget<MultiItemDropper<String>>(preview);
        expect(dropdown.style.fieldTextStyle!.fontFamily, expectedFieldFont);
        expect(dropdown.style.popupTextStyle!.fontFamily, expectedItemFont);
        expect(tester.widget<OptionPicker<String>>(picker).value, font);
        expect(
          tester
              .widget<Text>(
                find.descendant(of: choice, matching: find.byType(Text)),
              )
              .style!
              .fontWeight,
          FontWeight.bold,
        );
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'option picker wraps choices within narrow space and keeps them tappable',
    (tester) async {
      String? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 72,
                child: OptionPicker<String>(
                  options: const ['A', 'B', 'C'],
                  value: 'A',
                  onChanged: (value) => chosen = value,
                  optionBuilder: (value, selected) =>
                      SizedBox(width: 32, height: 32, child: Text(value)),
                ),
              ),
            ),
          ),
        ),
      );
      final first = find.byKey(const ValueKey('A'));
      final last = find.byKey(const ValueKey('C'));
      expect(
        tester.getTopLeft(last).dy,
        greaterThan(tester.getTopLeft(first).dy),
      );
      await tester.tap(last);
      expect(chosen, 'C');
      expect(tester.takeException(), isNull);
    },
  );
}
