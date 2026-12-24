import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/main.dart';
import 'package:item_dropper_demo/demos/add_item_demos.dart';
import 'package:item_dropper_demo/demos/decoration_demo.dart';
import 'package:item_dropper_demo/demos/demo_data.dart';
import 'package:item_dropper_demo/demos/typography_demo.dart';

void main() {
  testWidgets('selection and settings changes stay inside their owning demo', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(2400, 2500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: DropdownTestPage()));
    await tester.pumpAndSettle();
    final fruit = find.descendant(
      of: find.byKey(const ValueKey('demo1')),
      matching: find.byType(SingleItemDropper<String>),
    );
    final number = find.descendant(
      of: find.byKey(const ValueKey('demo2')),
      matching: find.byType(SingleItemDropper<int>),
    );
    final limited = find.descendant(
      of: find.byKey(const ValueKey('demo6')),
      matching: find.byType(MultiItemDropper<String>),
    );
    final numberBefore = tester.widget(number);
    Future<void> choose(Finder dropdown, String label) async {
      await tester.ensureVisible(dropdown);
      await tester.tap(
        find.descendant(of: dropdown, matching: find.byType(TextField)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await choose(fruit, 'Apple');
    expect(tester.widget(number), same(numberBefore));
    final fruitBefore = tester.widget<SingleItemDropper<String>>(fruit);
    await choose(limited, 'Item 1');
    expect(tester.widget(fruit), same(fruitBefore));
    final limitedBefore = tester.widget<MultiItemDropper<String>>(limited);
    final border = find.descendant(
      of: find.byKey(const ValueKey('fieldBorderColorPicker')),
      matching: find.byKey(const ValueKey<Color>(Colors.red)),
    );
    await tester.ensureVisible(border);
    await tester.tap(border);
    await tester.pumpAndSettle();
    expect(tester.widget(fruit), same(fruitBefore));
    expect(tester.widget(limited), same(limitedBefore));
    final decorated = find.descendant(
      of: find.byType(DecorationDemo),
      matching: find.byType(MultiItemDropper<String>),
    );
    final decorationBefore = tester.widget<MultiItemDropper<String>>(decorated);
    expect(
      (decorationBefore.style.fieldDecoration!.border! as Border).top.color,
      Colors.red,
    );
    final fontPlus = find
        .descendant(
          of: find.byType(TypographyDemo),
          matching: find.byIcon(Icons.add),
        )
        .first;
    await tester.ensureVisible(fontPlus);
    await tester.tap(fontPlus);
    await tester.pumpAndSettle();
    final typography = tester.widget<MultiItemDropper<String>>(
      find.descendant(
        of: find.byType(TypographyDemo),
        matching: find.byType(MultiItemDropper<String>),
      ),
    );
    expect(typography.style.fieldTextStyle!.fontSize, 15);
    expect(tester.widget(decorated), same(decorationBefore));
    expect(tester.widget(fruit), same(fruitBefore));
    expect(tester.widget(limited), same(limitedBefore));
    expect(fruitBefore.selectedItem!.label, 'Apple');
    expect(limitedBefore.selectedItems!.single.label, 'Item 1');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'two mutable demo instances own independent lists and selections',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                Expanded(child: AddSingleDemo(key: ValueKey('leftDemo'))),
                Expanded(child: AddSingleDemo(key: ValueKey('rightDemo'))),
              ],
            ),
          ),
        ),
      );
      final left = find.descendant(
        of: find.byKey(const ValueKey('leftDemo')),
        matching: find.byType(SingleItemDropper<String>),
      );
      final right = find.descendant(
        of: find.byKey(const ValueKey('rightDemo')),
        matching: find.byType(SingleItemDropper<String>),
      );
      final rightBefore = tester.widget<SingleItemDropper<String>>(right);
      await tester.enterText(
        find.descendant(of: left, matching: find.byType(TextField)),
        'Extra task',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add "Extra task"'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SingleItemDropper<String>>(left).selectedItem!.label,
        'Extra task',
      );
      expect(
        tester
            .widget<SingleItemDropper<String>>(left)
            .items
            .map((item) => item.label),
        contains('Extra task'),
      );
      expect(tester.widget(right), same(rightBefore));
      expect(rightBefore.selectedItem, isNull);
      expect(rightBefore.items, hasLength(3));
      expect(DemoData.addEnabledItems, hasLength(3));
      expect(
        () => DemoData.addEnabledItems.add(
          const ItemDropperItem(value: 'x', label: 'x'),
        ),
        throwsUnsupportedError,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
