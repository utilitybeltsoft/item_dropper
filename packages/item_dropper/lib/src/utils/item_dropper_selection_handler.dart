import '../common/item_dropper_item.dart';
import '../common/item_dropper_localizations.dart';
import 'item_dropper_add_item_utils.dart';

/// Selection candidates and add-action dispatch shared by both widgets.
class ItemDropperSelectionHandler {
  /// Submit the highlighted selectable row, or the only selectable result.
  /// A disabled/stale highlighted row never silently selects a different row.
  static ItemDropperRow<T>? submitCandidate<T>({
    required List<ItemDropperRow<T>> items,
    required int highlightedIndex,
  }) {
    bool selectable(ItemDropperRow<T> item) =>
        item is! ItemDropperGroupHeader && item.isEnabled;
    if (highlightedIndex >= 0 && highlightedIndex < items.length) {
      final item = items[highlightedIndex];
      return selectable(item) ? item : null;
    }
    final candidates = items.where(selectable).iterator;
    if (!candidates.moveNext()) return null;
    final candidate = candidates.current;
    return candidates.moveNext() ? null : candidate;
  }

  /// Returns true for an add row, including cancellation or a missing callback.
  /// A handled row must not fall through to ordinary choice selection.
  /// Accepted items are delivered through [onItemCreated]; they need not already
  /// belong to the caller's source list. This handler never mutates that list.
  static bool handleAddItemIfNeeded<T>({
    required ItemDropperRow<T> item,
    required ItemDropperItem<T>? Function(String)? onAddItem,
    required void Function(ItemDropperItem<T>) onItemCreated,
    ItemDropperLocalizations? localizations,
  }) {
    // Check if this is an add item
    if (!ItemDropperAddItemUtils.isAddItem(item)) {
      return false;
    }

    // Extract search text and create new item
    final String searchText =
        ItemDropperAddItemUtils.extractSearchTextFromAddItem(item);

    if (searchText.isNotEmpty && onAddItem != null) {
      final ItemDropperItem<T>? newItem = onAddItem(searchText);

      if (newItem != null) {
        // Invoke callback to handle the new item (select it, update UI, etc.)
        onItemCreated(newItem);
      }
    }

    // Cancellation and unavailable creation also consume the add action.
    return true;
  }
}
