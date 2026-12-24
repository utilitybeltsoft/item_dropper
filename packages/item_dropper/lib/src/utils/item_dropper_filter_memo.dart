import '../common/item_dropper_item.dart';
import '../common/item_dropper_localizations.dart';

/// Shares O(1) result-key comparison between filtering paths.
///
/// Call [validateItems] when the owner receives an update that may have mutated
/// the same list in place. This keeps render-time cache hits constant-time.
class ItemDropperFilterMemo<T> {
  List<ItemDropperRow<T>>? _items;
  List<ItemDropperRow<T>>? _itemSnapshot;
  List<ItemDropperRow<T>>? _result;
  String? _query;
  bool? _isUserEditing;
  Set<T>? _selectedValues;
  int? _selectionVersion;
  bool? _hasAddItemCallback;
  ItemDropperLocalizations? _localizations;

  List<ItemDropperRow<T>> getOrCompute({
    required List<ItemDropperRow<T>> items,
    required String query,
    required bool isUserEditing,
    Set<T>? selectedValues,
    int? selectionVersion,
    required bool hasAddItemCallback,
    required ItemDropperLocalizations localizations,
    required List<ItemDropperRow<T>> Function() compute,
  }) {
    final result = _result;
    final sameItems = identical(_items, items);
    if (result != null &&
        sameItems &&
        _query == query &&
        _isUserEditing == isUserEditing &&
        _sameSelection(selectedValues, selectionVersion) &&
        _hasAddItemCallback == hasAddItemCallback &&
        identical(_localizations, localizations)) {
      return result;
    }

    final computed = compute();
    _items = items;
    if (!sameItems || _itemSnapshot == null) {
      _itemSnapshot = List<ItemDropperRow<T>>.of(items);
    }
    _result = computed;
    _query = query;
    _isUserEditing = isUserEditing;
    _selectedValues = selectedValues == null ? null : Set<T>.of(selectedValues);
    _selectionVersion = selectionVersion;
    _hasAddItemCallback = hasAddItemCallback;
    _localizations = localizations;
    return computed;
  }

  /// Invalidates a same-identity list after an owner-visible update.
  ///
  /// Replacing the list is detected by [getOrCompute] through identity and
  /// requires no validation scan.
  void validateItems(List<ItemDropperRow<T>> items) {
    if (!identical(_items, items) || _result == null) return;
    if (!_sameItemSnapshot(_itemSnapshot, items)) {
      _itemSnapshot = List<ItemDropperRow<T>>.of(items);
      _result = null;
    }
  }

  bool _sameSelection(Set<T>? values, int? version) {
    if (version != null || _selectionVersion != null) {
      return _selectionVersion == version;
    }
    final cachedValues = _selectedValues;
    if (cachedValues == null || values == null) return cachedValues == values;
    return cachedValues.length == values.length &&
        cachedValues.containsAll(values);
  }

  bool _sameItemSnapshot(
    List<ItemDropperRow<T>>? snapshot,
    List<ItemDropperRow<T>> items,
  ) {
    if (snapshot == null || snapshot.length != items.length) return false;
    for (var index = 0; index < items.length; index++) {
      if (!identical(snapshot[index], items[index])) return false;
    }
    return true;
  }

  void clear() {
    _items = null;
    _itemSnapshot = null;
    _result = null;
    _query = null;
    _isUserEditing = null;
    _selectedValues = null;
    _selectionVersion = null;
    _hasAddItemCallback = null;
    _localizations = null;
  }
}
