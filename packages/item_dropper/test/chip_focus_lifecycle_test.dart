import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/multi/multi_select_field.dart';

Finder chipLabel(String label) => find.descendant(
  of: find.byType(MultiSelectField<String>),
  matching: find.text(label),
);

FocusNode chipNode(WidgetTester tester, String label) => tester
    .widget<Focus>(
      find.ancestor(of: chipLabel(label), matching: find.byType(Focus)).first,
    )
    .focusNode!;

const _items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
  ItemDropperItem(value: 'c', label: 'Cherry'),
];

final chipRemoveButtons = find.byWidgetPredicate(
  (widget) =>
      widget is Tooltip && widget.message?.startsWith('Remove ') == true,
);

void main() {
  testWidgets('tapping the editor or field padding leaves chip focus', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MultiItemDropper<String>(
            items: _items,
            selectedItems: [_items.first],
            onChanged: (_) => fail('Moving focus must preserve the selection'),
            sizing: const ItemDropperSizing(width: 400),
          ),
        ),
      ),
    );
    final field = find.byType(MultiSelectField<String>);
    final focus = tester.widget<MultiSelectField<String>>(field).focusManager;
    final input = find.byType(TextField);
    for (final padding in [false, true]) {
      await tester.tap(chipLabel('Apple'));
      await tester.pumpAndSettle();
      expect(chipNode(tester, 'Apple').hasPrimaryFocus, isTrue);
      if (padding) {
        await tester.tapAt(
          tester.getRect(field).centerLeft + const Offset(2, 0),
        );
      } else {
        await tester.tap(input);
      }
      await tester.pumpAndSettle();
      expect(focus.isTextFieldFocused, isTrue);
      expect(focus.focusNode.hasPrimaryFocus, isTrue);
      expect(find.text('Banana'), findsOneWidget);
    }
  });

  testWidgets('close cancels a pending target and releases actual chip focus', (
    tester,
  ) async {
    final controller = ItemDropperController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MultiItemDropper<String>(
            items: _items,
            selectedItems: [_items.first],
            controller: controller,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 400),
          ),
        ),
      ),
    );
    controller.open();
    await tester.pumpAndSettle();
    final focus = tester
        .widget<MultiSelectField<String>>(find.byType(MultiSelectField<String>))
        .focusManager;
    final node = chipNode(tester, 'Apple');
    final transitions = <bool>[];
    node.addListener(() => transitions.add(node.hasFocus));
    final input = tester.widget<TextField>(find.byType(TextField)).focusNode!;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    controller.close();
    await tester.pumpAndSettle();
    expect(transitions.where((focused) => focused), isEmpty);
    expect(node.hasFocus, isFalse);
    expect(input.hasFocus, isFalse);
    expect(focus.focusTarget, isNull);
    expect(focus.isTextFieldFocused, isFalse);

    // The arrow reopens through gainFocus without explicitly targeting the field.
    await tester.tap(find.byIcon(Icons.arrow_drop_down));
    await tester.pumpAndSettle();
    expect(input.hasPrimaryFocus, isTrue);
    expect(focus.isTextFieldFocused, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
    controller.close();
    await tester.pumpAndSettle();
    expect(node.hasFocus, isFalse);
    expect(input.hasFocus, isFalse);
    expect(focus.focusTarget, isNull);
    expect(focus.isTextFieldFocused, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unrelated rebuilds preserve chip and outside focus', (
    tester,
  ) async {
    final outside = FocusNode();
    addTearDown(outside.dispose);
    var size = 10.0;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return Column(
                children: [
                  MultiItemDropper<String>(
                    items: _items,
                    selectedItems: _items.take(2).toList(),
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 400),
                    style: ItemDropperStyle(
                      fieldTextStyle: TextStyle(fontSize: size),
                    ),
                  ),
                  TextButton(
                    focusNode: outside,
                    onPressed: () {},
                    child: const Text('Outside'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    final node = chipNode(tester, 'Apple');
    expect(node.hasPrimaryFocus, isTrue);
    expect(find.text('Cherry'), findsOneWidget);
    final transitions = <bool>[];
    node.addListener(() => transitions.add(node.hasFocus));
    for (var i = 0; i < 4; i++) {
      rebuild(() => size++);
      await tester.pumpAndSettle();
      expect(node.hasPrimaryFocus, isTrue);
      expect(chipNode(tester, 'Apple'), same(node));
      expect(transitions, isEmpty);
    }
    outside.requestFocus();
    await tester.pumpAndSettle();
    expect(outside.hasPrimaryFocus, isTrue);
    expect(find.text('Cherry'), findsNothing);
    rebuild(() => size++);
    await tester.pumpAndSettle();
    expect(outside.hasPrimaryFocus, isTrue);
    expect(transitions.where((focused) => focused), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'arrow traversal moves actual focus and delete keeps selection synchronized',
    (tester) async {
      var selection = _items.take(2).toList();
      final changes = <List<ItemDropperItem<String>>>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => MultiItemDropper<String>(
                items: _items,
                selectedItems: selection,
                onChanged: (value) => setState(() {
                  selection = value;
                  changes.add(value);
                }),
                sizing: ItemDropperSizing(width: 400),
              ),
            ),
          ),
        ),
      );
      final input = tester.widget<TextField>(find.byType(TextField)).focusNode!;
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(chipNode(tester, 'Apple').hasPrimaryFocus, isTrue);
      expect(input.hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(chipNode(tester, 'Banana').hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(chipNode(tester, 'Apple').hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(input.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(chipNode(tester, 'Banana').hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(selection, [_items.first]);
      expect(chipRemoveButtons, findsOneWidget);
      expect(chipNode(tester, 'Apple').hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(selection, isEmpty);
      expect(chipRemoveButtons, findsNothing);
      expect(input.hasFocus, isTrue);
      expect(changes, [
        [_items.first],
        <ItemDropperItem<String>>[],
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  for (final clear in [false, true]) {
    testWidgets(
      'pending chip focus is cancelled by ${clear ? 'removal' : 'disabling'}',
      (tester) async {
        var enabled = true;
        var selection = [_items.first];
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return MultiItemDropper<String>(
                    items: _items,
                    selectedItems: selection,
                    isSelectionControlled: true,
                    enabled: enabled,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 400),
                  );
                },
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        final node = chipNode(tester, 'Apple');
        final transitions = <bool>[];
        node.addListener(() => transitions.add(node.hasFocus));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        rebuild(() {
          if (clear) {
            selection = [];
          } else {
            enabled = false;
          }
        });
        await tester.pumpAndSettle();
        expect(transitions.where((focused) => focused), isEmpty);
        expect(chipLabel('Apple'), clear ? findsNothing : findsOneWidget);
        if (!clear) {
          // A disabled tap must not queue focus for when the field is enabled.
          final field = find.byType(MultiSelectField<String>);
          final focus = tester
              .widget<MultiSelectField<String>>(field)
              .focusManager;
          await tester.tap(chipLabel('Apple'));
          await tester.pumpAndSettle();
          expect(focus.focusTarget, isNull);
          expect(node.hasFocus, isFalse);

          rebuild(() => enabled = true);
          await tester.pumpAndSettle();
          expect(transitions.where((focused) => focused), isEmpty);
          expect(node.hasFocus, isFalse);

          await tester.tap(chipLabel('Apple'));
          await tester.pumpAndSettle();
          expect(node.hasPrimaryFocus, isTrue);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
