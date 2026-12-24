import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/demos/add_item_demos.dart';
import 'package:item_dropper_demo/demos/delete_items_demo.dart';
import 'package:item_dropper_demo/demos/disabled_items_demo.dart';
import 'package:item_dropper_demo/demos/enabled_dropdown_demo.dart';
import 'package:item_dropper_demo/form_integration_demo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../support/native_test_helpers.dart';

void desktopWorkflows() {
  testWidgets('filtered Number 10 survives mouse-down and keyboard editing', (
    tester,
  ) async {
    await startTester(tester);
    final numbers = demo('demo2', SingleItemDropper<int>);
    await open(tester, numbers);
    await type(tester, numbers, 'Number 10');
    expect(row('Number 1'), findsNothing);
    final pointer = await tester.startGesture(
      tester.getCenter(row('Number 10')),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(row('Number 10'), findsOneWidget);
    await pointer.up();
    await tester.pumpAndSettle();
    expect(
      tester.widget<SingleItemDropper<int>>(numbers).selectedItem!.value,
      10,
    );
    expect(
      tester.widget<TextField>(input(numbers)).controller!.text,
      'Number 10',
    );

    await open(tester, numbers);
    await type(tester, numbers, 'Number 2');
    // Navigate from an explicit hover on Number 2: down to 20, down to 21,
    // then back up to 20 before submitting.
    await pointer.moveTo(tester.getCenter(row('Number 2')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    // The platform sends Enter to an editing field as a text-input action.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      tester.widget<SingleItemDropper<int>>(numbers).selectedItem!.value,
      20,
    );
    await open(tester, numbers);
    await type(tester, numbers, 'unfinished');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(popup, findsNothing);
    expect(
      tester.widget<TextField>(input(numbers)).controller!.text,
      'Number 20',
    );

    final cities = demo('demo7', SingleItemDropper<String>);
    await open(tester, cities);
    await type(tester, cities, 'New York');
    await pointer.moveTo(tester.getCenter(input(cities)));
    await tester.pumpAndSettle();
    expect(row('New York'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      tester.widget<SingleItemDropper<String>>(cities).selectedItem!.value,
      'nyc',
    );
  });

  testWidgets(
    'controller commands, Tab, validation, save and reset work in a dialog',
    (tester) async {
      await startTester(tester);
      await tap(tester, find.text('Try controllers and form validation'));
      final dialog = find.byType(FormIntegrationDemo);
      final single = find.descendant(
        of: dialog,
        matching: find.byType(SingleItemDropper<String>),
      );
      final multi = find.descendant(
        of: dialog,
        matching: find.byType(MultiItemDropper<String>),
      );
      await command(tester, 'validateForm');
      expect(find.text('Choose a favorite fruit.'), findsOneWidget);
      expect(find.text('Choose at least two fruits.'), findsOneWidget);
      await command(tester, 'singleOpen');
      expect(row('Apple'), findsOneWidget);
      await command(tester, 'singleClose');
      expect(popup, findsNothing);
      await command(tester, 'singleFocus');
      expect(
        tester.widget<TextField>(input(single)).focusNode!.hasFocus,
        isTrue,
      );
      await command(tester, 'singleOpen');
      // Tab must move focus; the exact suffix-button traversal order is
      // platform-dependent. Explicit Close is checked separately.
      final previousFocus = FocusManager.instance.primaryFocus;
      await pressTab(tester);
      expect(FocusManager.instance.primaryFocus, isNot(same(previousFocus)));
      await command(tester, 'singleClose');
      expect(popup, findsNothing);
      await command(tester, 'singleOpen');
      await choose(tester, 'Apple');
      await command(tester, 'multiOpen');
      await choose(tester, 'Apple');
      await choose(tester, 'Banana');
      await command(tester, 'validateForm');
      expect(find.text('Saved: Apple; Apple, Banana'), findsOneWidget);
      expect(popup, findsNothing);
      await command(tester, 'singleOpen');
      await type(tester, single, 'unfinished');
      await command(tester, 'resetForm');
      expect(popup, findsNothing);
      expect(
        tester.widget<SingleItemDropper<String>>(single).selectedItem,
        isNull,
      );
      expect(
        tester.widget<MultiItemDropper<String>>(multi).selectedItems,
        isEmpty,
      );
      expect(tester.widget<TextField>(input(single)).controller!.text, isEmpty);
      expect(find.text('Choose a favorite fruit.'), findsNothing);
      await command(tester, 'singleOpen');
      await choose(tester, 'Cherry');
      await command(tester, 'singleClear');
      expect(
        tester.widget<SingleItemDropper<String>>(single).selectedItem,
        isNull,
      );
      await tap(tester, find.text('Done'));
      expect(dialog, findsNothing);
      await open(tester, demo('demo1', SingleItemDropper<String>));
      await choose(tester, 'Banana');
    },
  );

  for (final multi in [false, true]) {
    testWidgets(
      'add and remove a new ${multi ? 'multi' : 'single'} choice without deleting data',
      (tester) async {
        await startTester(tester);
        final dropdown = find.descendant(
          of: find.byType(multi ? AddMultiDemo : AddSingleDemo),
          matching: find.byType(
            multi ? MultiItemDropper<String> : SingleItemDropper<String>,
          ),
        );
        await open(tester, dropdown);
        await type(tester, dropdown, 'Native new fruit');
        await choose(tester, 'Add "Native new fruit"');
        if (multi) {
          expect(
            tester
                .widget<MultiItemDropper<String>>(dropdown)
                .selectedItems!
                .single
                .value,
            'native_new_fruit',
          );
          await tap(tester, tooltip('Remove Native new fruit'));
          expect(
            tester.widget<MultiItemDropper<String>>(dropdown).selectedItems,
            isEmpty,
          );
          expect(
            tester
                .widget<MultiItemDropper<String>>(dropdown)
                .items
                .any((item) => item.label == 'Native new fruit'),
            isTrue,
          );
        } else {
          expect(
            tester
                .widget<SingleItemDropper<String>>(dropdown)
                .selectedItem!
                .value,
            'native_new_fruit',
          );
          await tap(tester, control(dropdown, Icons.clear));
          expect(
            tester.widget<SingleItemDropper<String>>(dropdown).selectedItem,
            isNull,
          );
          expect(
            tester
                .widget<SingleItemDropper<String>>(dropdown)
                .items
                .any((item) => item.label == 'Native new fruit'),
            isTrue,
          );
        }
      },
    );
  }

  testWidgets('source deletion supports cancel, confirm and refill', (
    tester,
  ) async {
    await startTester(tester);
    final dropdown = find.descendant(
      of: find.byType(DeleteItemsDemo),
      matching: find.byType(MultiItemDropper<String>),
    );
    await open(tester, dropdown);
    await choose(tester, 'Deletable 2');
    Future<void> requestDelete() async {
      if (popup.evaluate().isEmpty) await open(tester, dropdown);
      await tester.tap(
        row('Deletable 1'),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.text('Delete "Deletable 1"?'), findsOneWidget);
    }

    await requestDelete();
    await tap(tester, find.widgetWithText(TextButton, 'Cancel'));
    expect(
      tester
          .widget<MultiItemDropper<String>>(dropdown)
          .items
          .any((item) => item.label == 'Deletable 1'),
      isTrue,
    );
    await requestDelete();
    await tap(tester, find.widgetWithText(TextButton, 'Delete'));
    expect(
      tester
          .widget<MultiItemDropper<String>>(dropdown)
          .items
          .any((item) => item.label == 'Deletable 1'),
      isFalse,
    );
    expect(
      tester
          .widget<MultiItemDropper<String>>(dropdown)
          .selectedItems!
          .single
          .value,
      'd2',
    );
    if (popup.evaluate().isNotEmpty) {
      await tap(tester, control(dropdown, Icons.arrow_drop_up));
    }
    await tap(tester, find.text('Refill items'));
    expect(
      tester.widget<MultiItemDropper<String>>(dropdown).items,
      hasLength(10),
    );
    expect(
      tester.widget<MultiItemDropper<String>>(dropdown).selectedItems,
      isEmpty,
    );
  });

  testWidgets(
    'disabled choices and fields reject interaction; selection limits recover after chip removal',
    (tester) async {
      await startTester(tester);
      final disabled = find.descendant(
        of: find.byType(DisabledItemsDemo),
        matching: find.byType(SingleItemDropper<String>),
      );
      await open(tester, disabled);
      await choose(tester, 'Item 2');
      expect(
        tester.widget<SingleItemDropper<String>>(disabled).selectedItem,
        isNull,
      );
      await choose(tester, 'Item 3');
      expect(
        tester.widget<SingleItemDropper<String>>(disabled).selectedItem!.value,
        'e3',
      );
      final enabledDemo = find.byType(EnabledDropdownDemo);
      final checkbox = find.descendant(
        of: enabledDemo,
        matching: find.byType(Checkbox),
      );
      final field = find.descendant(
        of: enabledDemo,
        matching: find.byType(SingleItemDropper<String>),
      );
      await tap(tester, checkbox);
      expect(tester.widget<SingleItemDropper<String>>(field).enabled, isFalse);
      await tester.ensureVisible(input(field));
      // This disabled control intentionally rejects pointer hit testing.
      await tester.tap(input(field), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      await tap(tester, checkbox);
      await open(tester, field);
      await choose(tester, 'Apple');
      expect(
        tester.widget<SingleItemDropper<String>>(field).selectedItem!.value,
        'apple',
      );

      final limited = demo('demo6', MultiItemDropper<String>);
      await open(tester, limited);
      for (var i = 1; i <= 4; i++) {
        await choose(tester, 'Item $i');
      }
      expect(popup, findsNothing);
      await open(tester, limited);
      expect(row('Reached maximum allowed items'), findsOneWidget);
      expect(row('Item 5'), findsNothing);
      expect(
        tester.widget<MultiItemDropper<String>>(limited).selectedItems,
        hasLength(4),
      );
      await tap(tester, tooltip('Remove Item 2'));
      if (popup.evaluate().isEmpty) await open(tester, limited);
      await choose(tester, 'Item 5');
      expect(
        tester
            .widget<MultiItemDropper<String>>(limited)
            .selectedItems!
            .map((item) => item.value),
        ['item1', 'item3', 'item4', 'item5'],
      );
    },
  );

  testWidgets('long popup scrolling and desktop resizing preserve selections', (
    tester,
  ) async {
    final window = await startTester(tester);
    final large = demo('demo4', SingleItemDropper<int>);
    final label = tester.widget<SingleItemDropper<int>>(large).items[20].label;
    await open(tester, large);
    final scrollable = find.descendant(
      of: popup,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(row(label), 200, scrollable: scrollable);
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
    await choose(tester, label);
    expect(
      tester.widget<SingleItemDropper<int>>(large).selectedItem!.value,
      20,
    );
    final state = tester.state(large);
    if (window != null) {
      final originalSize = window.size.toSize();
      addTearDown(() => window.setSize(originalSize.toNative(), false));
      window.setSize((originalSize * 0.8).toNative(), false);
      await tester.pumpAndSettle();
      expect(window.size.toSize().width, lessThan(originalSize.width));
      expect(tester.state(large), same(state));
      expect(
        tester.widget<SingleItemDropper<int>>(large).selectedItem!.value,
        20,
      );
    }
    await open(tester, large);
    await type(tester, large, 'Item 4999');
    final last = tester.widget<SingleItemDropper<int>>(large).items.last.label;
    await choose(tester, last);
    expect(
      tester.widget<SingleItemDropper<int>>(large).selectedItem!.value,
      4999,
    );
  });

  testWidgets('optional typing resets after closing the dialog popup', (
    tester,
  ) async {
    await startTester(tester);
    await tap(tester, find.text('Try optional search in a dialog'));
    final dropdown = find.byType(SingleItemDropper<String>).last;
    expect(tester.widget<TextField>(input(dropdown)).readOnly, isTrue);
    await open(tester, dropdown);
    await tap(tester, tooltip('Enable search keyboard'));
    expect(tester.widget<TextField>(input(dropdown)).readOnly, isFalse);
    await type(tester, dropdown, 'Ban');
    await choose(tester, 'Banana');
    expect(tester.widget<TextField>(input(dropdown)).readOnly, isTrue);
    expect(find.text('Selected: Banana'), findsOneWidget);
    await tap(tester, find.text('Done'));
    expect(popup, findsNothing);
  });
}
