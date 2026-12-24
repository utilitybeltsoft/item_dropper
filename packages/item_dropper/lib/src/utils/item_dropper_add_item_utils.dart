import '../common/item_dropper_item.dart';
import '../common/item_dropper_localizations.dart';
import 'item_dropper_search_text.dart';

/// Shared utilities for "add item" functionality in dropdowns
class ItemDropperAddItemUtils {
  /// Check if an item is the special "add" item.
  static bool isAddItem<T>(ItemDropperRow<T> item) =>
      item is ItemDropperAddAction;

  /// Read the original text stored on an internal add-action row.
  /// Other row types are never interpreted as add actions based on their label.
  static String extractSearchTextFromAddItem<T>(ItemDropperRow<T> item) {
    return item is ItemDropperAddAction ? item.searchText : '';
  }

  /// Create an "add item" for the given search text
  ///
  /// [searchText] - The search text entered by the user
  /// [originalItems] - Retained for compatibility; may be empty.
  /// [localizations] - Optional localizations (defaults to English).
  ///
  /// This action has no value and is rendered through popupAddItemBuilder.
  static ItemDropperAddAction createAddItem<T>(
    String searchText,
    List<ItemDropperRow<T>> originalItems, {
    ItemDropperLocalizations? localizations,
  }) {
    final loc = localizations ?? ItemDropperLocalizations.english;
    return ItemDropperAddAction(
      label: loc.formatAddItemLabel(searchText),
      searchText: searchText,
    );
  }

  /// Add "add item" to filtered list if conditions are met
  static List<ItemDropperRow<T>> addAddItemIfNeeded<T>({
    required List<ItemDropperRow<T>> filteredItems,
    required String searchText,
    required List<ItemDropperRow<T>> originalItems,
    required bool Function() hasOnAddItemCallback,
    ItemDropperLocalizations? localizations,
    bool foldDiacritics = true,
  }) {
    // Add "add item" row if search text exists, callback is provided, and there's no exact match
    final String trimmedSearchText = searchText.trim();
    if (trimmedSearchText.isNotEmpty && hasOnAddItemCallback()) {
      final normalizedSearchText = ItemDropperSearchText.normalize(
        trimmedSearchText,
        foldDiacritics: foldDiacritics,
      );
      // Match the active search policy, including its accent-folding option.
      final bool hasExactMatch = originalItems.any(
        (item) =>
            item is! ItemDropperGroupHeader &&
            ItemDropperSearchText.normalize(
                  item.label.trim(),
                  foldDiacritics: foldDiacritics,
                ) ==
                normalizedSearchText,
      );

      // Show add item if there's no exact match (even if there are partial matches)
      if (!hasExactMatch) {
        final addItem = createAddItem(
          trimmedSearchText,
          originalItems,
          localizations: localizations,
        );
        return [addItem, ...filteredItems];
      }
    }
    return filteredItems;
  }
}
