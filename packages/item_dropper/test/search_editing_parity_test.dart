import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
];

Widget _demo(
  bool multi,
  bool typing,
  ItemDropperController controller, {
  ItemDropperSearch<String>? search,
  ValueChanged<String>? onSearchChanged,
}) => MaterialApp(
  home: Scaffold(
    body: multi
        ? MultiItemDropper<String>(
            items: _items,
            typingMode: typing
                ? ItemDropperTypingMode.typing
                : ItemDropperTypingMode.browse,
            controller: controller,
            search: search,
            onSearchChanged: onSearchChanged,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 300),
          )
        : SingleItemDropper<String>(
            items: _items,
            typingMode: typing
                ? ItemDropperTypingMode.typing
                : ItemDropperTypingMode.browse,
            controller: controller,
            search: search,
            onSearchChanged: onSearchChanged,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 300),
          ),
  ),
);

void main() {
  for (final multi in [false, true]) {
    testWidgets(
      'reports raw edits once and only loads distinct trimmed queries: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        final edits = <String>[];
        final loads = <String>[];
        await tester.pumpWidget(
          _demo(
            multi,
            true,
            controller,
            onSearchChanged: edits.add,
            search: ItemDropperSearch<String>(
              debounce: Duration.zero,
              load: (query) async {
                loads.add(query);
                return _items;
              },
            ),
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        final input = find.byType(TextField);
        tester.widget<TextField>(input).controller!.text = 'Set by code';
        await tester.pumpAndSettle();
        expect(edits, isEmpty);
        expect(loads, ['']);

        await tester.enterText(input, ' ban ');
        await tester.pumpAndSettle();
        await tester.enterText(input, 'ban');
        await tester.pumpAndSettle();
        tester.widget<TextField>(input).controller!.selection =
            const TextSelection.collapsed(offset: 1);
        await tester.pumpAndSettle();
        expect(edits, [' ban ', 'ban']);
        expect(loads, ['', 'ban']);

        await tester.tap(find.text('Banana').last);
        await tester.pumpAndSettle();
        controller.clear();
        await tester.pumpAndSettle();
        expect(edits, [' ban ', 'ban']);
        expect(loads, isNot(contains('Banana')));
      },
    );

    testWidgets('a search callback can close the popup: multi=$multi', (
      tester,
    ) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _demo(
          multi,
          true,
          controller,
          onSearchChanged: (_) => controller.close(),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      final popup = find.byKey(const ValueKey('follower_300.0'));
      expect(popup, findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ban');
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
    });

    for (final typing in [false, true]) {
      testWidgets(
        'text selection follows editing mode: multi=$multi typing=$typing',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(_demo(multi, typing, controller));
          final field = tester.widget<TextField>(find.byType(TextField));
          expect(field.readOnly, !typing);
          expect(field.enableInteractiveSelection, typing);
        },
      );
    }
    testWidgets('immediate close and reopen keeps field focus: multi=$multi', (
      tester,
    ) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_demo(multi, true, controller));
      final input = find.byType(TextField);
      await tester.tap(input);
      await tester.pumpAndSettle();
      final node = tester.widget<TextField>(input).focusNode!;
      expect(node.hasPrimaryFocus, isTrue);
      expect(find.text('Banana'), findsOneWidget);

      controller.close();
      controller.open();
      await tester.pumpAndSettle();
      expect(node.hasPrimaryFocus, isTrue);
      expect(find.text('Banana'), findsOneWidget);
    });
    testWidgets(
      'field tap and repeated open preserve editing range: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(_demo(multi, true, controller));
        controller.open();
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Apple');
        await tester.pumpAndSettle();
        var field = tester.widget<TextField>(find.byType(TextField));
        const range = TextSelection(baseOffset: 1, extentOffset: 3);
        field.controller!.selection = range;
        // EditableText sets the native caret/range before calling onTap.
        field.onTap!();
        await tester.pumpAndSettle();
        field = tester.widget<TextField>(find.byType(TextField));
        expect(field.controller!.selection, range);
        controller.open();
        await tester.pumpAndSettle();
        expect(field.controller!.selection, range);
        expect(field.controller!.text, 'Apple');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
