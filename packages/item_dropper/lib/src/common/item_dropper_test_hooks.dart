import 'package:material_ui/material_ui.dart';

import 'keyboard_navigation_manager.dart';

/// Narrow app-level test hooks for observing or replacing a dropdown helper.
///
/// These hooks are optional. Default widgets construct the standard manager.
class ItemDropperTestHooks<T> {
  const ItemDropperTestHooks({this.keyboardNavigationFactory});

  /// Creates the keyboard-navigation manager used by a dropdown.
  ///
  /// Tests can return a [KeyboardNavigationManager] subclass to observe or
  /// customize key handling while exercising the real widget tree.
  final KeyboardNavigationManager<T> Function({
    required VoidCallback onRequestRebuild,
    required VoidCallback onEscape,
    required VoidCallback onOpenDropdown,
  })?
  keyboardNavigationFactory;

  /// Creates the configured manager, falling back to the package default.
  KeyboardNavigationManager<T> createKeyboardNavigationManager({
    required VoidCallback onRequestRebuild,
    required VoidCallback onEscape,
    required VoidCallback onOpenDropdown,
  }) =>
      keyboardNavigationFactory?.call(
        onRequestRebuild: onRequestRebuild,
        onEscape: onEscape,
        onOpenDropdown: onOpenDropdown,
      ) ??
      KeyboardNavigationManager<T>(
        onRequestRebuild: onRequestRebuild,
        onEscape: onEscape,
        onOpenDropdown: onOpenDropdown,
      );
}
