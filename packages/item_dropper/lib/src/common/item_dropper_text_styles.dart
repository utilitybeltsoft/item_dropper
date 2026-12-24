import 'package:material_ui/material_ui.dart';

import 'item_dropper_constants.dart';

/// Shared field and selected-chip text styling.
class ItemDropperTextStyles {
  const ItemDropperTextStyles._();

  /// Popup font size follows the resolved field size unless explicitly set.
  /// Keep popup colors independent so selected and disabled rows retain theirs.
  static TextStyle popup({
    required ThemeData theme,
    TextStyle? fieldStyle,
    TextStyle? style,
  }) {
    final size = field(style: fieldStyle, theme: theme).fontSize;
    return (style ?? const TextStyle()).copyWith(
      fontSize: style?.fontSize ?? size,
    );
  }

  /// Preserve custom typography, or supply the default field font size.
  /// Explicit colors take precedence. Otherwise resolve theme-aware defaults,
  /// including a disabled foreground when [enabled] is false.
  static TextStyle field({
    TextStyle? style,
    bool? enabled,
    ThemeData? theme,
    Color? defaultColor,
  }) {
    final base = (style ?? const TextStyle()).copyWith(
      fontSize: style?.fontSize ?? ItemDropperConstants.kDefaultFieldFontSize,
    );
    if (enabled == null && theme == null) return base;
    final scheme = (theme ?? ThemeData.light()).colorScheme;
    return base.copyWith(
      color:
          style?.color ??
          (enabled == false
              ? scheme.onSurface.withValues(alpha: 0.38)
              : defaultColor ?? scheme.onSurface),
    );
  }
}
