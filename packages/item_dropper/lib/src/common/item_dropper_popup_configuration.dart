import 'package:material_ui/material_ui.dart';

import 'item_dropper_constants.dart';
import 'item_dropper_item.dart';
import 'item_dropper_localizations.dart';
import 'item_dropper_search.dart';

/// Sizing and typography inputs used to calculate popup row extents.
/// The caller supplies the current rows separately, including filtered results.
class ItemDropperRowStyle {
  const ItemDropperRowStyle({
    this.baseContentHeight = ItemDropperConstants.kMinimumTapTarget,
    required this.itemHeight,
    required this.fieldTextStyle,
    required this.popupTextStyle,
    required this.popupGroupHeaderStyle,
    required this.borderInsets,
    required this.hasCustomBuilder,
    this.hasCustomGroupHeaderBuilder = false,
    required this.highlightMatches,
    required this.foldDiacritics,
    required this.matchHighlightStyle,
  });

  final double baseContentHeight;
  final double? itemHeight;
  final TextStyle? fieldTextStyle;
  final TextStyle? popupTextStyle;
  final TextStyle? popupGroupHeaderStyle;
  final EdgeInsetsGeometry? borderInsets;
  final bool hasCustomBuilder;
  final bool hasCustomGroupHeaderBuilder;
  final bool highlightMatches;
  final bool foldDiacritics;
  final TextStyle? matchHighlightStyle;
}

/// Rendering options for a popup, independent of a dropdown widget or its State.
class ItemDropperPopupConfiguration<T> {
  const ItemDropperPopupConfiguration({
    required this.rows,
    required this.popupWidth,
    required this.maxDropdownHeight,
    required this.elevation,
    required this.showScrollbar,
    required this.scrollbarThickness,
    required this.itemBuilder,
    required this.addItemBuilder,
    required this.groupHeaderBuilder,
    required this.localizations,
    required this.search,
  });

  final ItemDropperRowStyle rows;
  final double? popupWidth;
  final double maxDropdownHeight;
  final double elevation;
  final bool showScrollbar;
  final double scrollbarThickness;
  final Widget Function(BuildContext, ItemDropperItem<T>, bool)? itemBuilder;
  final Widget Function(BuildContext, ItemDropperAddAction)? addItemBuilder;
  final Widget Function(BuildContext, ItemDropperGroupHeader)?
  groupHeaderBuilder;
  final ItemDropperLocalizations localizations;
  final ItemDropperSearch<T>? search;
}
