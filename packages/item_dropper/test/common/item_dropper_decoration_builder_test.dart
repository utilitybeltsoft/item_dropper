import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/item_dropper_decoration_builder.dart';

const _decoration = BoxDecoration(color: Colors.orange);

void main() {
  test(
    'builder uses current theme and disabled state without invalidation',
    () {
      final builder = ItemDropperDecorationBuilder();
      final light = ThemeData.light();
      final dark = ThemeData.dark();
      builder.configureTheme(light);
      final first = builder.get(isFocused: false);
      builder.configureTheme(dark);
      final second = builder.get(isFocused: false);
      expect(
        (first.gradient! as LinearGradient).colors.first,
        light.colorScheme.surface,
      );
      expect(
        (second.gradient! as LinearGradient).colors.first,
        dark.colorScheme.surface,
      );
      expect((second.border! as Border).top.color, dark.colorScheme.outline);
      builder.configureTheme(dark, enabled: false);
      expect(
        (builder.get(isFocused: true).border! as Border).top.color,
        dark.colorScheme.onSurface.withValues(alpha: 0.12),
      );
      expect(
        builder.get(isFocused: false, customDecoration: _decoration),
        same(_decoration),
      );
    },
  );
}
