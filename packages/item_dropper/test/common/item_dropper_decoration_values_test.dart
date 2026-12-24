import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/item_dropper_decoration_builder.dart';

void main() {
  group('ItemDropperDecorationBuilder', () {
    final scheme = ThemeData.light().colorScheme;
    test('returns custom decoration without replacing it', () {
      final manager = ItemDropperDecorationBuilder();
      const customDecoration = BoxDecoration(color: Colors.red);

      expect(
        manager.get(isFocused: false, customDecoration: customDecoration),
        same(customDecoration),
      );
    });

    test('builds equal fresh decorations when inputs do not change', () {
      final manager = ItemDropperDecorationBuilder();

      final first = manager.get(isFocused: false);
      final second = manager.get(isFocused: false);

      expect(second, equals(first));
      expect(second, isNot(same(first)));
    });

    test('uses the current focus state for the border color', () {
      final manager = ItemDropperDecorationBuilder();

      final unfocused = manager.get(isFocused: false);
      final focused = manager.get(isFocused: true);

      expect((unfocused.border! as Border).top.color, scheme.outline);
      expect((focused.border! as Border).top.color, scheme.primary);
      expect(manager.get(isFocused: false), equals(unfocused));
    });

    test('uses the current radius, width, and gradient color', () {
      final manager = ItemDropperDecorationBuilder();

      final first = manager.get(
        isFocused: false,
        borderRadius: 8,
        borderWidth: 1,
        gradientEndColor: Colors.grey,
      );
      final second = manager.get(
        isFocused: false,
        borderRadius: 10,
        borderWidth: 3,
        gradientEndColor: Colors.red,
      );

      expect(first.borderRadius, BorderRadius.circular(8));
      expect((first.border! as Border).top.width, 1);
      expect((first.gradient! as LinearGradient).colors.last, Colors.grey);
      expect(second.borderRadius, BorderRadius.circular(10));
      expect((second.border! as Border).top.width, 3);
      expect((second.gradient! as LinearGradient).colors.last, Colors.red);
    });

    test('uses custom gradient end color', () {
      final manager = ItemDropperDecorationBuilder();

      final decoration = manager.get(
        isFocused: false,
        gradientEndColor: const Color(0xFFE5E5E5),
      );

      final gradient = decoration.gradient as LinearGradient;
      expect(gradient.colors, [scheme.surface, const Color(0xFFE5E5E5)]);
    });
  });
}
