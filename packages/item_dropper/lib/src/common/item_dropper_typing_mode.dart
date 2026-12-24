import 'item_dropper_keyboard_policy.dart';

/// How a dropdown offers text entry. Search matching/loading is configured
/// separately through ItemDropperSearch.
enum ItemDropperTypingMode {
  /// Immediate typing on desktop; browse-only on Android, iOS and Fuchsia.
  automatic,

  /// Browse and choose items without typing or a search button.
  browse,

  /// Allow typing immediately, including the software keyboard on touch devices.
  typing,

  /// Start read-only and offer a button to activate typing until the popup closes.
  searchButton,
}

/// Resolve automatic mode to the platform default.
ItemDropperTypingMode resolveItemDropperTypingMode({
  required ItemDropperTypingMode typingMode,
}) {
  return typingMode == ItemDropperTypingMode.automatic
      ? (defaultItemDropperShowKeyboard
            ? ItemDropperTypingMode.typing
            : ItemDropperTypingMode.browse)
      : typingMode;
}
