import '../common/item_dropper_item.dart';

/// Finds dropdown rows while keeping duplicate values and row types distinct.
class ItemDropperItemsUtils {
  /// Finds [item] while preserving duplicate-instance position when possible.
  ///
  /// Identity is preferred because two rows may intentionally share a value.
  /// Choices use their value as a fallback.
  /// Headers use their label, and add actions use their query.
  static int findItemIndex<T>(
    List<ItemDropperRow<T>> items,
    ItemDropperRow<T> item,
  ) {
    final identityIndex = items.indexWhere(
      (candidate) => identical(candidate, item),
    );
    if (identityIndex >= 0) {
      return identityIndex;
    }

    return items.indexWhere((candidate) {
      if (candidate is ItemDropperItem<T> && item is ItemDropperItem<T>) {
        return candidate.value == item.value;
      }
      if (candidate is ItemDropperAddAction && item is ItemDropperAddAction) {
        return candidate.searchText == item.searchText;
      }
      if (candidate is ItemDropperGroupHeader &&
          item is ItemDropperGroupHeader) {
        return candidate.label == item.label;
      }
      return false;
    });
  }
}
