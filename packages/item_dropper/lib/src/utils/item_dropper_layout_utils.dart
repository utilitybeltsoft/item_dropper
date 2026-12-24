import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_item.dart';

import 'package:item_dropper/src/common/item_dropper_constants.dart';

import '../common/item_dropper_popup_configuration.dart';
import '../common/item_dropper_sizing.dart';
import '../common/item_dropper_text_styles.dart';
import 'item_dropper_search_text.dart';

/// Shared layout calculations for item dropper widgets.
class ItemDropperLayoutUtils {
  const ItemDropperLayoutUtils._();

  static double configuredItemHeight<T>({
    required BuildContext context,
    required ItemDropperRowStyle style,
    required List<ItemDropperRow<T>> items,
    String searchText = '',
  }) {
    final popupStyle = ItemDropperTextStyles.popup(
      theme: Theme.of(context),
      fieldStyle: style.fieldTextStyle,
      style: style.popupTextStyle,
    );
    if (style.itemHeight != null) return style.itemHeight!;
    final scaler = MediaQuery.textScalerOf(context);
    final border =
        style.borderInsets?.resolve(Directionality.of(context)).vertical ?? 2;
    double heightFor(TextStyle textStyle) => ItemDropperMetrics(
      baseContentHeight: style.baseContentHeight,
      style: textStyle,
      scaler: scaler,
    ).rowHeight(border);
    var height = heightFor(popupStyle);
    // Custom row builders own their typography; itemHeight sets their extent.
    if (!style.hasCustomGroupHeaderBuilder &&
        items.any((item) => item is ItemDropperGroupHeader)) {
      final header = popupStyle.merge(style.popupGroupHeaderStyle);
      final text = TextPainter(
        text: TextSpan(
          text: 'Mg',
          style: Theme.of(context).textTheme.bodyMedium!.merge(header),
        ),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      height = math.max(
        height,
        math.max(
          heightFor(header),
          text.height +
              ItemDropperConstants.kDropdownGroupHeaderVerticalPadding * 2 +
              border,
        ),
      );
      text.dispose();
    }
    if (!style.hasCustomBuilder &&
        searchText.isNotEmpty &&
        style.highlightMatches &&
        items.any(
          (item) =>
              item is! ItemDropperGroupHeader &&
              item is! ItemDropperAddAction &&
              ItemDropperSearchText.matchRanges(
                item.label,
                searchText,
                foldDiacritics: style.foldDiacritics,
              ).isNotEmpty,
        )) {
      height = math.max(
        height,
        heightFor(popupStyle.merge(style.matchHighlightStyle)),
      );
    }
    return height;
  }

  /// Reads the visible field bounds.
  static double? visibleFieldHeight(GlobalKey fieldKey) {
    final box = fieldKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) return box.size.height;
    return null;
  }

  /// Explicit row height wins. A supplied custom field height is retained;
  /// automatic rows otherwise scale from their own popup font size.
  static double calculateEffectiveItemHeight({
    required double? itemHeight,
    required TextStyle? popupTextStyle,
    double? fieldHeight,
    TextScaler textScaler = TextScaler.noScaling,
    double borderHeight = 2,
  }) {
    if (itemHeight != null) {
      return itemHeight;
    }
    if (fieldHeight != null && fieldHeight.isFinite && fieldHeight > 0) {
      return fieldHeight;
    }

    return ItemDropperMetrics(
      baseContentHeight: ItemDropperConstants.kMinimumTapTarget,
      style: popupTextStyle,
      scaler: textScaler,
    ).rowHeight(borderHeight);
  }
}
