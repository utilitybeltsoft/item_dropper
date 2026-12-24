/// Callback type for dropdown item selection
typedef ItemDropperItemCallback<T> = void Function(
  ItemDropperItem<T>? selected,
);

/// A dropdown row. Only [ItemDropperItem] carries a selectable value.
sealed class ItemDropperRow<T> {
  const ItemDropperRow();

  String get label;
  bool get isDeletable;
  bool get isEnabled;
}

/// A selectable choice with a typed value and display label.
class ItemDropperItem<T> extends ItemDropperRow<T> {
  /// Value associated with this item.
  /// Headers and add actions are separate row types and have no value.
  final T value;

  /// Text displayed for this item.
  @override
  final String label;

  /// Whether this item can be deleted through the dropdown UI.
  /// Deletion also requires the dropdown's `onDeleteItem` callback, which
  /// updates the caller-owned data source after confirmation. This flag does
  /// not control selection clearing or removal of a selected chip.
  @override
  final bool isDeletable;

  /// Whether this item is enabled (selectable) in the dropdown.
  /// Disabled items are rendered but cannot be selected.
  @override
  final bool isEnabled;

  const ItemDropperItem({
    required this.value,
    required this.label,
    this.isDeletable = false,
    this.isEnabled = true,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ItemDropperItem<T> &&
            other.value == value &&
            other.label == label &&
            other.isDeletable == isDeletable &&
            other.isEnabled == isEnabled;
  }

  @override
  int get hashCode {
    return Object.hash(value, label, isDeletable, isEnabled);
  }
}

/// A structural group label, independent of any choice value type.
final class ItemDropperGroupHeader extends ItemDropperRow<Never> {
  const ItemDropperGroupHeader({required this.label});

  @override
  final String label;
  @override
  bool get isDeletable => false;
  @override
  bool get isEnabled => false;

  @override
  bool operator ==(Object other) =>
      other is ItemDropperGroupHeader && other.label == label;
  @override
  int get hashCode => Object.hash(ItemDropperGroupHeader, label);
}

/// Offers to create a choice from the original trimmed query.
/// No choice value exists until onAddItem returns an item.
final class ItemDropperAddAction extends ItemDropperRow<Never> {
  const ItemDropperAddAction({required this.searchText, required this.label});

  final String searchText;
  @override
  final String label;
  @override
  bool get isDeletable => false;
  @override
  bool get isEnabled => true;

  @override
  bool operator ==(Object other) =>
      other is ItemDropperAddAction &&
      other.searchText == searchText &&
      other.label == label;
  @override
  int get hashCode => Object.hash(ItemDropperAddAction, searchText, label);
}
