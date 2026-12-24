import 'package:flutter/foundation.dart';

import '../common/item_dropper_item.dart';

/// Manages selection state for multi-select dropdown
class MultiSelectSelectionManager<T> {
  /// Current limit. Updating it preserves existing selections.
  int? maxSelected;

  /// Optional local-change observer. Parent notification remains caller-owned.
  final VoidCallback onSelectionChanged;

  List<ItemDropperItem<T>> _selected = [];
  Set<T> _selectedValues = {};
  List<ItemDropperItem<T>> _selectedSnapshot = const [];
  Set<T> _selectedValuesSnapshot = const {};
  int _selectionVersion = 0;

  MultiSelectSelectionManager({
    this.maxSelected,
    this.onSelectionChanged = _ignoreSelectionChange,
  });

  static void _ignoreSelectionChange() {}

  /// Get current selected items
  List<ItemDropperItem<T>> get selected => _selectedSnapshot;

  /// Get selected values as a Set for O(1) lookups
  Set<T> get selectedValues => _selectedValuesSnapshot;

  /// Get count of selected items
  int get selectedCount => _selected.length;

  int get selectionVersion => _selectionVersion;

  /// Check if an item is selected
  bool isSelected(ItemDropperItem<T> item) {
    return _selectedValues.contains(item.value);
  }

  /// Check if maxSelected limit has been reached
  bool isMaxReached() {
    return maxSelected != null && _selected.length >= maxSelected!;
  }

  /// Check if below maxSelected limit (or no limit set)
  bool isBelowMax() {
    return maxSelected == null || _selected.length < maxSelected!;
  }

  /// Returns true only when a new value was added below the current limit.
  bool addItem(ItemDropperItem<T> item) {
    if (isMaxReached() || isSelected(item)) return false;
    _selected.add(item);
    _selectedValues.add(item.value);
    _selectionVersion++;
    _refreshSnapshots();
    onSelectionChanged();
    return true;
  }

  /// Remove an item from the selection (keeps both List and Set in sync)
  void removeItem(T value) {
    if (_selectedValues.contains(value)) {
      _selected.removeWhere((item) => item.value == value);
      _selectedValues.remove(value);
      _selectionVersion++;
      _refreshSnapshots();
      onSelectionChanged();
    }
  }

  /// Sync selected items from external source (keeps both List and Set in sync)
  void syncItems(List<ItemDropperItem<T>> items) {
    _selected = List<ItemDropperItem<T>>.of(items);
    _selectedValues = _selected.map((item) => item.value).toSet();
    _selectionVersion++;
    _refreshSnapshots();
  }

  /// Clear all selections
  void clear() {
    if (_selected.isNotEmpty) {
      _selected.clear();
      _selectedValues.clear();
      _selectionVersion++;
      _refreshSnapshots();
      onSelectionChanged();
    }
  }

  void _refreshSnapshots() {
    _selectedSnapshot = List.unmodifiable(_selected);
    _selectedValuesSnapshot = Set.unmodifiable(_selectedValues);
  }
}
