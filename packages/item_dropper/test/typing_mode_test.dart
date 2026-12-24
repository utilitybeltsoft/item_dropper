import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 1, label: 'One'),
  ItemDropperItem(value: 2, label: 'Two'),
];

ItemDropperBase<int> _field(
  bool multi,
  ItemDropperTypingMode mode, {
  bool enabled = true,
}) => multi
    ? MultiItemDropper<int>(
        items: _items,
        typingMode: mode,
        enabled: enabled,
        onChanged: (_) {},
      )
    : SingleItemDropper<int>(
        items: _items,
        typingMode: mode,
        enabled: enabled,
        onChanged: (_) {},
      );

void main() {
  for (final multi in [false, true]) {
    testWidgets('disabling resets active temporary search: multi=$multi', (
      tester,
    ) async {
      Future<void> showField({required bool enabled}) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: _field(
                multi,
                ItemDropperTypingMode.searchButton,
                enabled: enabled,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final keyboard = find.widgetWithIcon(IconButton, Icons.keyboard_outlined);
      TextField input() => tester.widget<TextField>(find.byType(TextField));
      await showField(enabled: true);
      await tester.tap(keyboard);
      await tester.pumpAndSettle();
      final focus = input().focusNode!;
      expect(focus.hasFocus, isTrue);
      expect(input().readOnly, isFalse);
      expect(find.text('One'), findsOneWidget);

      await showField(enabled: false);
      expect(focus.hasFocus, isFalse);
      expect(input().readOnly, isTrue);
      expect(find.text('One'), findsNothing);
      expect(tester.widget<IconButton>(keyboard).onPressed, isNull);

      await showField(enabled: true);
      expect(input().focusNode, same(focus));
      expect(input().readOnly, isTrue);
      expect(find.text('One'), findsNothing);
      await tester.tap(keyboard);
      await tester.pumpAndSettle();
      expect(input().readOnly, isFalse);
      expect(find.text('One'), findsOneWidget);
    });

    for (final mode in ItemDropperTypingMode.values) {
      testWidgets(
        'mode reports and applies consistently: multi=$multi mode=$mode',
        (tester) async {
          final widget = _field(multi, mode);
          final desktop = [
            TargetPlatform.macOS,
            TargetPlatform.windows,
            TargetPlatform.linux,
          ].contains(defaultTargetPlatform);
          final effective = mode == ItemDropperTypingMode.automatic
              ? (desktop
                    ? ItemDropperTypingMode.typing
                    : ItemDropperTypingMode.browse)
              : mode;
          expect(widget.resolvedTypingMode, effective);
          await tester.pumpWidget(MaterialApp(home: Scaffold(body: widget)));
          final input = tester.widget<TextField>(find.byType(TextField));
          expect(
            input.readOnly,
            effective == ItemDropperTypingMode.browse ||
                effective == ItemDropperTypingMode.searchButton,
          );
          expect(
            find.byIcon(Icons.keyboard_outlined),
            effective == ItemDropperTypingMode.searchButton
                ? findsOneWidget
                : findsNothing,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
