import 'package:material_ui/material_ui.dart';

import 'item_dropper_popup_configuration.dart';
import 'item_dropper_item.dart';
import 'item_dropper_text_styles.dart';
import 'keyboard_navigation_manager.dart';
import '../utils/item_dropper_layout_utils.dart';
import '../utils/item_dropper_overlay_content.dart';
import '../utils/item_dropper_popup_item_builder.dart';
import '../utils/item_dropper_dropdown_item_renderer.dart';
import '../utils/item_dropper_overlay_builder.dart';

/// Composes popup rows and informational content from explicit interaction hooks.
class DropdownPopup<T> {
  const DropdownPopup({
    required this.configuration,
    required this.layerLink,
    required this.scrollController,
    required this.keyboard,
    required this.isSelected,
    required this.onSelect,
    this.onDelete,
    this.searchText = '',
  });
  final ItemDropperPopupConfiguration<T> configuration;
  final LayerLink layerLink;
  final ScrollController scrollController;
  final KeyboardNavigationManager<T> keyboard;
  final bool Function(ItemDropperRow<T>) isSelected;
  final ValueChanged<ItemDropperRow<T>> onSelect;
  final void Function(BuildContext, ItemDropperItem<T>)? onDelete;
  final String searchText;

  TextStyle _textStyle(BuildContext context) => ItemDropperTextStyles.popup(
    theme: Theme.of(context),
    fieldStyle: configuration.rows.fieldTextStyle,
    style: configuration.rows.popupTextStyle,
  );

  double _rowHeight(BuildContext context, List<ItemDropperRow<T>> items) =>
      ItemDropperLayoutUtils.configuredItemHeight(
        context: context,
        style: configuration.rows,
        items: items,
        searchText: searchText,
      );

  Widget buildList(BuildContext context, List<ItemDropperRow<T>> items) {
    keyboard.retainHoverRows({
      for (var index = 0; index < items.length; index++) index,
    });
    final itemHeight = _rowHeight(context, items);
    final builder = ItemDropperPopupItemBuilder.resolve(
      items: items,
      customBuilder: configuration.itemBuilder,
      addItemBuilder: configuration.addItemBuilder,
      groupHeaderBuilder: configuration.groupHeaderBuilder,
      localizations: configuration.localizations,
      popupTextStyle: _textStyle(context),
      popupGroupHeaderStyle: TextStyle(fontSize: _textStyle(context).fontSize)
          .merge(configuration.rows.popupGroupHeaderStyle),
      searchText: searchText,
      search: configuration.search,
    );
    return _build(context, items, (context, index, selected) {
      // The same row object can occur at multiple positions in the popup.
      final item = items[index];
      return ItemDropperDropdownItemRenderer.buildWithHover<T>(
        context: context,
        item: item,
        isSelected: selected,
        itemIndex: index,
        filteredItems: items,
        isHovered: keyboard.hoverListenable(index),
        keyboardHighlightIndex: keyboard.keyboardHighlightIndex,
        setHoverIndex: (index) => keyboard.hoverIndex = index,
        onHoverExit: () => keyboard.clearHoverIndex(index),
        onTap: () => onSelect(item),
        customBuilder: (context, _, selected) =>
            builder(context, index, selected),
        itemHeight: itemHeight,
        onRequestDelete: onDelete,
      );
    }, itemHeight: itemHeight);
  }

  Widget buildInfo(
    BuildContext context,
    String message, {
    VoidCallback? onRetry,
  }) {
    return _build(
      context,
      const [],
      (_, _, _) => const SizedBox.shrink(),
      content: ItemDropperWidgetOverlayContent<T>(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                style:
                    ItemDropperTextStyles.popup(
                      theme: Theme.of(context),
                      fieldStyle: configuration.rows.fieldTextStyle,
                      style:
                          configuration.rows.popupTextStyle ??
                          configuration.rows.fieldTextStyle,
                    ).copyWith(
                      color:
                          configuration.rows.popupTextStyle?.color ??
                          configuration.rows.fieldTextStyle?.color ??
                          Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              if (onRetry != null)
                TextButton(
                  onPressed: onRetry,
                  child: Text(configuration.localizations.retrySearch),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _build(
    BuildContext context,
    List<ItemDropperRow<T>> items,
    Widget Function(BuildContext, int, bool) builder, {
    ItemDropperOverlayContent<T>? content,
    double? itemHeight,
  }) {
    final resolvedItemHeight = itemHeight ?? _rowHeight(context, items);
    return ItemDropperOverlayBuilder.buildContent<T>(
      context: context,
      content:
          content ??
          ItemDropperListOverlayContent<T>(
            items: items,
            isSelected: isSelected,
            builder: builder,
            showScrollbar: configuration.showScrollbar,
            scrollbarThickness: configuration.scrollbarThickness,
            itemHeight: resolvedItemHeight,
          ),
      maxDropdownHeight: configuration.maxDropdownHeight,
      popupWidth: configuration.popupWidth,
      scrollController: scrollController,
      layerLink: layerLink,
      elevation: configuration.elevation,
    );
  }
}
