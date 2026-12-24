/// Shared UI constants for dropdown components
class ItemDropperConstants {
  // Layout constants
  static const double kDropdownMargin = 4.0;
  static const double kDefaultMaxDropdownHeight = 200.0;
  static const double kDropdownElevation = 4.0;
  static const double kSelectedItemBackgroundAlpha = 0.12;
  static const int kNoHighlight = -1;

  // Scroll constants
  static const int kMaxScrollRetries = 10;
  static const Duration kScrollAnimationDuration = Duration(milliseconds: 200);

  // Dropdown item styling constants
  static const double kDefaultFieldFontSize = 14.0;
  static const double kDropdownItemFontSize = kDefaultFieldFontSize;
  static const double kDropdownItemHorizontalPadding = 12.0;
  static const double kDropdownGroupHeaderVerticalPadding = 6.0;
  static const int kDropdownGroupHeaderAlpha = 200;
  static const double kDropdownSeparatorWidth = 1.0;
  static const double kDropdownDeleteIconSize = 16.0;
  static const double kDropdownTextToDeleteIconSpacing = 8.0;

  /// Default interactive target size, meeting Android (48) and iOS (44).
  static const double kMinimumTapTarget = 48.0;

  // Suffix icon layout
  static const double kIconSize = 16.0;
  static const double kIconButtonSize = 24.0;

  // Scrollbar constants
  static const double kDefaultScrollbarThickness = 6.0;
}
