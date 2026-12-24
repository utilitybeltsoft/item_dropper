import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_constants.dart';
import '../common/item_dropper_localizations.dart';
import '../common/item_dropper_item.dart';
import '../common/item_dropper_search.dart';
import 'item_dropper_search_text.dart';

/// Builds the default visual contents for dropdown popup rows.
class ItemDropperPopupItemBuilder {
  const ItemDropperPopupItemBuilder._();

  /// Resolve custom row rendering or use default rendering with group
  /// separators based on the current popup list, including filtered lists.
  static Widget Function(BuildContext, int index, bool isSelected) resolve<T>({
    required List<ItemDropperRow<T>> items,
    Widget Function(BuildContext, ItemDropperItem<T>, bool)? customBuilder,
    Widget Function(BuildContext, ItemDropperAddAction)? addItemBuilder,
    Widget Function(BuildContext, ItemDropperGroupHeader)? groupHeaderBuilder,
    ItemDropperLocalizations? localizations,
    TextStyle? popupTextStyle,
    TextStyle? popupGroupHeaderStyle,
    String searchText = '',
    ItemDropperSearch<T>? search,
  }) {
    return (context, index, isSelected) {
      final item = items[index];
      // Never expose the internal value-less sentinel to an item builder.
      if (item is ItemDropperAddAction) {
        if (addItemBuilder != null) {
          return addItemBuilder(context, item);
        }
      } else if (item is ItemDropperGroupHeader) {
        if (groupHeaderBuilder != null) {
          return groupHeaderBuilder(context, item);
        }
      } else if (item is ItemDropperItem<T> && customBuilder != null) {
        return customBuilder(context, item, isSelected);
      }
      final hasPrevious = index > 0;
      return build(
        context,
        item,
        isSelected,
        popupTextStyle: popupTextStyle,
        popupGroupHeaderStyle: popupGroupHeaderStyle,
        searchText: searchText,
        search: search,
        hasPreviousItem: hasPrevious,
        previousItemIsGroupHeader:
            hasPrevious && items[index - 1] is ItemDropperGroupHeader,
      );
    };
  }

  /// Default popup row builder for dropdown items.
  static Widget build<T>(
    BuildContext context,
    ItemDropperRow<T> item,
    bool isSelected, {
    TextStyle? popupTextStyle,
    TextStyle? popupGroupHeaderStyle,
    bool hasPreviousItem = false,
    bool previousItemIsGroupHeader = false,
    String searchText = '',
    ItemDropperSearch<T>? search,
  }) {
    final scheme = Theme.of(context).colorScheme;
    if (item is ItemDropperGroupHeader) {
      final defaultGroupStyle = TextStyle(
        fontSize: ItemDropperConstants.kDropdownItemFontSize,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.onSurface
            .withAlpha(ItemDropperConstants.kDropdownGroupHeaderAlpha),
      );

      final bool showSeparator = hasPreviousItem && !previousItemIsGroupHeader;

      final headerContent = Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ItemDropperConstants.kDropdownItemHorizontalPadding,
          vertical: ItemDropperConstants.kDropdownGroupHeaderVerticalPadding,
        ),
        child: Text(
          item.label,
          style: defaultGroupStyle.merge(popupGroupHeaderStyle),
        ),
      );

      if (showSeparator) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: ItemDropperConstants.kDropdownSeparatorWidth,
              child: Container(color: scheme.outlineVariant),
            ),
            headerContent,
          ],
        );
      }

      return headerContent;
    }

    final defaultItemStyle = TextStyle(
      color: isSelected ? scheme.onSecondaryContainer : scheme.onSurface,
      fontSize: ItemDropperConstants.kDropdownItemFontSize,
    );
    final TextStyle baseStyle = defaultItemStyle.merge(popupTextStyle);
    final bool isDisabled = !item.isEnabled;
    final TextStyle effectiveTextStyle = isDisabled
        ? baseStyle.copyWith(
            color:
                popupTextStyle?.color ??
                scheme.onSurface.withValues(alpha: 0.38),
          )
        : baseStyle;
    final bool isDeletable = item.isDeletable;
    final ranges =
        (search?.highlightMatches ?? true) && item is! ItemDropperAddAction
        ? ItemDropperSearchText.matchRanges(
            item.label,
            searchText,
            foldDiacritics: search?.foldDiacritics ?? true,
          )
        : const <({int start, int end})>[];
    Widget label;
    if (ranges.isEmpty) {
      label = Text(
        item.label,
        style: effectiveTextStyle,
        overflow: TextOverflow.ellipsis,
      );
    } else {
      final emphasis = const TextStyle(
        fontWeight: FontWeight.bold,
        decoration: TextDecoration.underline,
      ).merge(search?.matchHighlightStyle);
      final spans = <TextSpan>[];
      var offset = 0;
      for (final range in ranges) {
        if (offset < range.start) {
          spans.add(TextSpan(text: item.label.substring(offset, range.start)));
        }
        spans.add(
          TextSpan(
            text: item.label.substring(range.start, range.end),
            style: emphasis,
          ),
        );
        offset = range.end;
      }
      if (offset < item.label.length) {
        spans.add(TextSpan(text: item.label.substring(offset)));
      }
      label = Text.rich(
        TextSpan(children: spans),
        style: effectiveTextStyle,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Container(
      color: isSelected ? scheme.secondaryContainer : null,
      padding: const EdgeInsets.symmetric(
        horizontal: ItemDropperConstants.kDropdownItemHorizontalPadding,
        vertical: 0,
      ),
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: label),
          if (isDeletable) ...[
            const SizedBox(
              width: ItemDropperConstants.kDropdownTextToDeleteIconSpacing,
            ),
            Icon(
              Icons.delete_outline,
              size: ItemDropperConstants.kDropdownDeleteIconSize,
              color: isDisabled
                  ? scheme.onSurface.withValues(alpha: 0.38)
                  : scheme.error,
            ),
          ],
        ],
      ),
    );
  }
}
