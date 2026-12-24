import '../common/item_dropper_item.dart';
import '../common/item_dropper_search.dart';
import 'item_dropper_search_text.dart';

/// Filters current item contents without caching labels or result lists.
class ItemDropperFilterUtils<T> {
  ItemDropperSearch<T>? _search;
  void configureSearch(ItemDropperSearch<T>? search) {
    _search = search;
  }

  /// Get filtered items based on search text
  List<ItemDropperRow<T>> getFiltered(
    List<ItemDropperRow<T>> items,
    String searchText, {
    bool isUserEditing = false,
    Set<T>? excludeValues,
  }) {
    if (_search != null || (isUserEditing && searchText.trim().isNotEmpty)) {
      return _withPolicy(
        items,
        searchText.trim(),
        isUserEditing,
        excludeValues,
      );
    }
    // Browsing without a custom policy keeps the original fast path.
    if (excludeValues == null || excludeValues.isEmpty) return items;
    return items
        .where(
          (item) =>
              item is! ItemDropperItem<T> ||
              item is ItemDropperGroupHeader ||
              !excludeValues.contains(item.value),
        )
        .toList();
  }

  List<ItemDropperRow<T>> _withPolicy(
    List<ItemDropperRow<T>> items,
    String query,
    bool editing,
    Set<T>? excluded,
  ) {
    final activeQuery = editing ? query : '';
    final exclusions = excluded ?? <T>{};
    final policy = _search ?? ItemDropperSearch<T>();
    final normalizedQuery = ItemDropperSearchText.normalize(
      activeQuery,
      foldDiacritics: policy.foldDiacritics,
    );
    final searching = activeQuery.isNotEmpty;
    final grouped = !searching || policy.retainGroupHeaders;
    bool matches(ItemDropperItem<T> item) =>
        item is! ItemDropperAddAction &&
        !exclusions.contains(item.value) &&
        (!searching ||
            (policy.filter?.call(item, activeQuery) ??
                (policy.load != null ||
                    (normalizedQuery.isNotEmpty &&
                        ItemDropperSearchText.normalize(
                          item.label.trim(),
                          foldDiacritics: policy.foldDiacritics,
                        ).contains(normalizedQuery)))));
    List<ItemDropperItem<T>> rank(List<ItemDropperItem<T>> rows) {
      if (policy.compare == null) return rows;
      final indexed = rows.asMap().entries.toList();
      indexed.sort((a, b) {
        final order = policy.compare!(a.value, b.value, activeQuery);
        return order != 0 ? order : a.key.compareTo(b.key);
      });
      return indexed.map((entry) => entry.value).toList();
    }

    final result = <ItemDropperRow<T>>[];
    if (!grouped) {
      result.addAll(
        rank(
          items
              .whereType<ItemDropperItem<T>>()
              .where((item) => item is! ItemDropperGroupHeader && matches(item))
              .toList(),
        ),
      );
    } else {
      ItemDropperRow<T>? header;
      var rows = <ItemDropperItem<T>>[];
      void flush() {
        if (header != null && (!searching || rows.isNotEmpty)) {
          result.add(header);
        }
        result.addAll(rank(rows));
        rows = [];
      }

      for (final item in items) {
        if (item is ItemDropperGroupHeader) {
          flush();
          header = item;
        } else if (item is ItemDropperItem<T> && matches(item)) {
          rows.add(item);
        }
      }
      flush();
    }
    return result;
  }
}
