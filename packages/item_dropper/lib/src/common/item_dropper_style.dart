import 'package:material_ui/material_ui.dart';

import 'item_dropper_constants.dart';

/// Shared visual settings for single- and multi-select dropdowns.
class ItemDropperStyle {
  const ItemDropperStyle({
    this.fieldTextStyle,
    this.popupTextStyle,
    this.popupGroupHeaderStyle,
    this.fieldDecoration,
    double? elevation,
    this.showScrollbar = true,
    this.scrollbarThickness = ItemDropperConstants.kDefaultScrollbarThickness,
  }) : elevation = elevation ?? ItemDropperConstants.kDropdownElevation;

  /// Input and selected-chip text styling.
  final TextStyle? fieldTextStyle;

  /// Default popup choice and add-action text styling.
  final TextStyle? popupTextStyle;

  /// Default group-header text styling.
  final TextStyle? popupGroupHeaderStyle;

  /// Optional field decoration.
  final BoxDecoration? fieldDecoration;

  /// Popup shadow elevation. Defaults to 4.
  final double elevation;

  /// Whether to show the popup scrollbar.
  final bool showScrollbar;

  /// Popup scrollbar thickness.
  final double scrollbarThickness;
}
