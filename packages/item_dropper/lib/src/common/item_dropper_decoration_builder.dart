import 'package:material_ui/material_ui.dart';

/// Builds field decoration from current theme, enabled and focus inputs.
/// Each [get] creates a fresh default decoration; custom decorations pass through.
/// No decoration cache or invalidation lifecycle is needed.
class ItemDropperDecorationBuilder {
  ItemDropperDecorationBuilder({ThemeData? theme})
    : _theme = theme ?? ThemeData.light();

  ThemeData _theme;
  bool _enabled = true;

  /// Supplies current visual inputs for subsequent [get] calls.
  /// This retains theme configuration, not a cached decoration.
  void configureTheme(ThemeData theme, {bool enabled = true}) {
    _theme = theme;
    _enabled = enabled;
  }

  /// Gets a custom decoration unchanged, or builds a fresh default decoration.
  ///
  /// If [customDecoration] is provided, returns it as-is without caching.
  /// Otherwise, generates a default decoration with focus-based border color:
  /// - Primary border when focused
  /// - Outline border when unfocused; reduced emphasis when disabled
  ///
  /// Parameters:
  ///   - [isFocused]: Current focus state
  ///   - [customDecoration]: Optional custom decoration (returned unchanged)
  ///   - [borderRadius]: Border radius for default decoration (default: 8.0)
  ///   - [borderWidth]: Border width for default decoration (default: 1.0)
  ///   - [gradientEndColor]: Optional bottom color for default gradient
  BoxDecoration get({
    required bool isFocused,
    BoxDecoration? customDecoration,
    double borderRadius = 8.0,
    double borderWidth = 1.0,
    Color? gradientEndColor,
  }) {
    if (customDecoration != null) {
      return customDecoration;
    }

    final scheme = _theme.colorScheme;
    return BoxDecoration(
      gradient: LinearGradient(
        colors: [
          scheme.surface,
          gradientEndColor ?? scheme.surfaceContainerLow,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      border: Border.all(
        color: !_enabled
            ? scheme.onSurface.withValues(alpha: 0.12)
            : isFocused
            ? scheme.primary
            : scheme.outline,
        width: borderWidth,
      ),
      borderRadius: BorderRadius.circular(borderRadius),
    );
  }
}
