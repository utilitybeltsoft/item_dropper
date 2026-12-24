import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'item_dropper_constants.dart';

/// Field and popup sizing options shared by single- and multi-select.
///
/// Fields follow typography and text scaling. [itemHeight] only overrides
/// popup rows. Omit it for automatic rows that follow popup typography.
class ItemDropperSizing {
  const ItemDropperSizing({
    this.width,
    this.popupWidth,
    this.maxDropdownHeight = ItemDropperConstants.kDefaultMaxDropdownHeight,
    this.baseContentHeight = ItemDropperConstants.kMinimumTapTarget,
    this.itemHeight,
  }) : assert(
         width == null || (width >= 0 && width < double.infinity),
         'width must be null (automatic) or finite and non-negative.',
       ),
       assert(
         baseContentHeight >= ItemDropperConstants.kIconButtonSize &&
             baseContentHeight < double.infinity,
         'baseContentHeight must be finite and at least 24.',
       ),
       assert(
         itemHeight == null || (itemHeight > 0 && itemHeight < double.infinity),
         'itemHeight must be finite and greater than zero.',
       ),
       assert(
         maxDropdownHeight > 0 && maxDropdownHeight < double.infinity,
         'maxDropdownHeight must be finite and greater than zero.',
       ),
       assert(
         popupWidth == null || (popupWidth > 0 && popupWidth < double.infinity),
       );

  /// Field width. Null fills a bounded parent; unbounded parents use the
  /// field's fallback width.
  final double? width;

  /// Requested popup width. Null matches the measured field width. The popup
  /// may be clamped to the safe viewport.
  final double? popupWidth;

  /// Maximum popup height, clamped to available viewport space.
  final double maxDropdownHeight;

  /// Content height before borders at font size 14 and normal text scale.
  ///
  /// Defaults to 48 logical pixels. The minimum is 24. Fields and selected chips
  /// scale with the field font, and automatic rows scale with the popup font.
  /// Taller text and wrapped chips can need more room. Smaller sizes reduce
  /// the tap targets for field controls.
  final double baseContentHeight;

  /// Optional fixed popup row height for custom content. Leave null for rows
  /// that size automatically from popup typography.
  final double? itemHeight;
}

/// Sizing shared by fields, chips, buttons and automatic popup rows.
/// Each renderer supplies its own font and inherits the ambient text scale.
class ItemDropperMetrics {
  ItemDropperMetrics({
    required this.baseContentHeight,
    required TextStyle? style,
    required TextScaler scaler,
  }) : _fontSize = scaler.scale(
         style?.fontSize ?? ItemDropperConstants.kDefaultFieldFontSize,
       ),
       _lineHeight = style?.height ?? 1.2;

  final double baseContentHeight;
  final double _fontSize;
  final double _lineHeight;

  double get scale => _fontSize / ItemDropperConstants.kDefaultFieldFontSize;

  double get contentHeight =>
      math.max(ItemDropperConstants.kIconButtonSize, baseContentHeight * scale);

  double get controlSize =>
      math.min(contentHeight, ItemDropperConstants.kMinimumTapTarget);

  // Reduce the default 8 pixels per side as the available space shrinks.
  // At the smallest base height, leave all the space for text and icons.
  double get verticalPadding {
    const min = ItemDropperConstants.kIconButtonSize;
    const normal = ItemDropperConstants.kMinimumTapTarget;
    final fraction = ((baseContentHeight - min) / (normal - min)).clamp(
      0.0,
      1.0,
    );
    return 8 * fraction * scale;
  }

  double rowHeight(double border) =>
      math.max(contentHeight, _fontSize * _lineHeight + 2 * verticalPadding) +
      border;
}
