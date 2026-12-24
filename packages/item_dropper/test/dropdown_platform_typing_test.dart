import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
];

void main() {
  for (final multi in [false, true]) {
    testWidgets('automatic typing follows platform: multi=$multi', (
      tester,
    ) async {
      final desktop = [
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      ].contains(defaultTargetPlatform);
      final widget = multi
          ? MultiItemDropper<String>(items: _items, onChanged: (_) {})
          : SingleItemDropper<String>(items: _items, onChanged: (_) {});
      expect(
        widget.resolvedTypingMode,
        desktop ? ItemDropperTypingMode.typing : ItemDropperTypingMode.browse,
      );
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: widget)));
      expect(
        tester.widget<TextField>(find.byType(TextField)).readOnly,
        !desktop,
      );
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.all());

    for (final mode in ItemDropperTypingMode.values) {
      testWidgets('explicit mode controls editing: multi=$multi mode=$mode', (
        tester,
      ) async {
        final widget = multi
            ? MultiItemDropper<String>(
                items: _items,
                typingMode: mode,
                onChanged: (_) {},
              )
            : SingleItemDropper<String>(
                items: _items,
                typingMode: mode,
                onChanged: (_) {},
              );
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: widget)));
        final desktop = [
          TargetPlatform.macOS,
          TargetPlatform.windows,
          TargetPlatform.linux,
        ].contains(defaultTargetPlatform);
        final canType =
            mode == ItemDropperTypingMode.typing ||
            (mode == ItemDropperTypingMode.automatic && desktop);
        expect(
          tester.widget<TextField>(find.byType(TextField)).readOnly,
          !canType,
        );
        expect(
          find.byIcon(Icons.keyboard_outlined),
          mode == ItemDropperTypingMode.searchButton
              ? findsOneWidget
              : findsNothing,
        );
      }, variant: TargetPlatformVariant.all());
    }
  }
}
