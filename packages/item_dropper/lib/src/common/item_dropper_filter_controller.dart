import '../utils/item_dropper_add_item_utils.dart';
import '../utils/item_dropper_filter_memo.dart';
import '../utils/item_dropper_filter_utils.dart';
import 'item_dropper_item.dart';
import 'item_dropper_localizations.dart';
import 'item_dropper_search.dart';

/// Filters popup rows for one single-select or multi-select field.
/// It reuses results until source, query, selection, or add-row inputs change.
/// Call [validateItems] after an owner update that may mutate the same list.
class ItemDropperFilterController<T> {
  final _filterUtils = ItemDropperFilterUtils<T>();
  final _memo = ItemDropperFilterMemo<T>();
  bool _foldDiacritics = true;

  void configureSearch(ItemDropperSearch<T>? search) {
    _filterUtils.configureSearch(search);
    _foldDiacritics = search?.foldDiacritics ?? true;
    clearCache();
  }

  void clearCache() => _memo.clear();

  /// Call when an owner update may have changed [items] in place.
  void validateItems(List<ItemDropperRow<T>> items) =>
      _memo.validateItems(items);

  /// Only an active edit can narrow the list or offer to add the typed label.
  /// Excluded values still count as exact matches in the original list.
  List<ItemDropperRow<T>> filteredItems({
    required List<ItemDropperRow<T>> items,
    required String searchText,
    required bool isUserEditing,
    Set<T>? excludeValues,
    int? selectionVersion,
    required bool hasOnAddItemCallback,
    required ItemDropperLocalizations localizations,
  }) {
    return _memo.getOrCompute(
      items: items,
      query: searchText,
      isUserEditing: isUserEditing,
      selectedValues: excludeValues,
      selectionVersion: selectionVersion,
      hasAddItemCallback: hasOnAddItemCallback,
      localizations: localizations,
      compute: () {
        final result = _filterUtils.getFiltered(
          items,
          searchText,
          isUserEditing: isUserEditing,
          excludeValues: excludeValues,
        );
        if (!isUserEditing) return result;
        return ItemDropperAddItemUtils.addAddItemIfNeeded<T>(
          filteredItems: result,
          searchText: searchText,
          originalItems: items,
          hasOnAddItemCallback: () => hasOnAddItemCallback,
          localizations: localizations,
          foldDiacritics: _foldDiacritics,
        );
      },
    );
  }
}
