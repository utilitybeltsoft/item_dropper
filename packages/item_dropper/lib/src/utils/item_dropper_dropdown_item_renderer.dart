import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_constants.dart';
import '../common/item_dropper_item.dart';

/// Renders individual dropdown rows and their interaction states.
class ItemDropperDropdownItemRenderer {
  const ItemDropperDropdownItemRenderer._();

  /// Builds a complete dropdown item with MouseRegion and hover handling.
  static Widget buildWithHover<T>({
    required BuildContext context,
    required ItemDropperRow<T> item,
    required bool isSelected,
    required List<ItemDropperRow<T>> filteredItems,
    required int itemIndex,
    required ValueListenable<bool> isHovered,
    required int keyboardHighlightIndex,
    required void Function(int) setHoverIndex,
    required VoidCallback onHoverExit,
    required VoidCallback onTap,
    required Widget Function(BuildContext, ItemDropperRow<T>, bool)
    customBuilder,
    required double itemHeight,
    void Function(BuildContext context, ItemDropperItem<T> item)?
    onRequestDelete,
  }) {
    if (item is ItemDropperGroupHeader) {
      return build<T>(
        context: context,
        item: item,
        isHovered: false,
        isKeyboardHighlighted: false,
        isSelected: false,
        isSingleItem: false,
        onTap: () {},
        builder: customBuilder,
        itemHeight: itemHeight,
        onRequestDelete: null,
      );
    }

    return MouseRegion(
      onEnter: (event) {
        if (keyboardHighlightIndex == ItemDropperConstants.kNoHighlight) {
          setHoverIndex(itemIndex);
        }
      },
      onExit: (_) => onHoverExit(),
      child: ValueListenableBuilder<bool>(
        valueListenable: isHovered,
        builder: (context, hovered, _) => build<T>(
          context: context,
          item: item,
          isHovered:
              hovered &&
              keyboardHighlightIndex == ItemDropperConstants.kNoHighlight,
          isKeyboardHighlighted:
              itemIndex >= 0 && itemIndex == keyboardHighlightIndex,
          isSelected: isSelected,
          isSingleItem: filteredItems.length == 1,
          onTap: onTap,
          builder: customBuilder,
          itemHeight: itemHeight,
          onRequestDelete: onRequestDelete,
        ),
      ),
    );
  }

  /// Renders a dropdown item with hover/selection/keyboard highlight states.
  static Widget build<T>({
    required BuildContext context,
    required ItemDropperRow<T> item,
    required bool isHovered,
    required bool isKeyboardHighlighted,
    required bool isSelected,
    required bool isSingleItem,
    required VoidCallback onTap,
    required Widget Function(BuildContext, ItemDropperRow<T>, bool) builder,
    required double itemHeight,
    void Function(BuildContext context, ItemDropperItem<T> item)?
    onRequestDelete,
  }) {
    Widget itemContent = builder(context, item, isSelected);
    final isGroupHeader = item is ItemDropperGroupHeader;
    Color? background;

    if (isGroupHeader) {
      background = null;
    } else if (!item.isEnabled) {
      background = null;
    } else if (isKeyboardHighlighted || isHovered || isSingleItem) {
      background = Theme.of(context).hoverColor;
    } else if (isSelected) {
      background = Theme.of(context).colorScheme.secondary.withAlpha(
        (ItemDropperConstants.kSelectedItemBackgroundAlpha * 255).toInt(),
      );
    } else {
      background = null;
    }

    final bool isEnabled = item.isEnabled && !isGroupHeader;
    final requestDelete =
        onRequestDelete != null &&
            isEnabled &&
            item is ItemDropperItem<T> &&
            item.isDeletable
        ? () => onRequestDelete(context, item)
        : null;

    return Semantics(
      label: item.label,
      button: !isGroupHeader,
      enabled: isGroupHeader ? null : item.isEnabled,
      selected: isSelected,
      excludeSemantics: true,
      child: InkWell(
        hoverColor: Colors.transparent,
        onTap: isEnabled ? onTap : null,
        onSecondaryTap: requestDelete,
        onLongPress: requestDelete,
        child: SizedBox(
          height: itemHeight,
          child: ColoredBox(
            color: background ?? Colors.transparent,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: itemContent,
            ),
          ),
        ),
      ),
    );
  }
}
