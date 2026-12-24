import 'package:flutter/painting.dart';

import 'item_dropper_item.dart';

/// Matches a normal row against a trimmed, case-preserved query.
typedef ItemDropperSearchPredicate<T> = bool Function(
  ItemDropperItem<T> item,
  String query,
);

/// Query-aware ordering for normal rows; zero preserves their source order.
typedef ItemDropperSearchComparator<T> = int Function(
  ItemDropperItem<T> a,
  ItemDropperItem<T> b,
  String query,
);

/// Returns authoritative choices for a query, including optional group headers.
typedef ItemDropperSearchLoader<T> = Future<List<ItemDropperRow<T>>> Function(
  String query,
);

/// Optional search behavior shared by both dropdowns.
/// Callbacks receive a trimmed, case-preserved query. Default local matching
/// remains case-insensitive substring matching. Remote requests are identified
/// by query and loader (or [sourceKey]), not by this policy instance. Local
/// predicates and comparators may run repeatedly; keep them side-effect free.
class ItemDropperSearch<T> {
  const ItemDropperSearch({
    this.filter,
    this.compare,
    this.load,
    this.sourceKey,
    this.retainGroupHeaders = true,
    this.foldDiacritics = true,
    this.highlightMatches = true,
    this.matchHighlightStyle,
    this.debounce = const Duration(milliseconds: 250),
    this.onError,
  });

  /// Match normal rows during non-empty searches. Group headers are structural.
  final ItemDropperSearchPredicate<T>? filter;

  /// Sort/rank rows using the query. Ties preserve source order. Sorting stays
  /// within groups whenever group headers are displayed.
  final ItemDropperSearchComparator<T>? compare;

  /// Fetch authoritative results, including for an empty query when opened.
  /// Results are not substring-filtered again; [filter], if supplied, still
  /// applies. Multi-select continues to exclude selected values.
  final ItemDropperSearchLoader<T>? load;

  /// Optional remote-source identity, compared with `==` instead of [load].
  /// Use a stable key when rebuilding fresh loader closures for the same source.
  /// Change the key when captured source parameters change (for example category
  /// or account). Reusing it declares those closures interchangeable for results.
  /// Without a key, loader function equality identifies the source: stable
  /// functions and equal method tear-offs retain pending/completed requests;
  /// new closures count as a changed source. Ignored when [load] is null.
  final Object? sourceKey;

  /// Keep the preceding header of each non-empty matching group during search.
  /// Defaults to true, including for the built-in matcher without a policy.
  /// Set false to display matching rows without their group headers.
  /// Empty groups are omitted; group order is preserved.
  final bool retainGroupHeaders;

  /// Ignore canonically decomposable accents in the built-in local matcher.
  /// For example, "cafe" matches "Café" and decomposed "Cafe\u0301".
  /// Enabled by default. Original labels and callback queries are unchanged.
  /// This is not language-specific: å/ä match a, ñ matches n, and ü matches u.
  /// Set false when these letters must remain distinct in your language.
  /// Custom [filter] and
  /// remote [load] remain authoritative. This is not transliteration.
  final bool foldDiacritics;

  /// Emphasize case-insensitive label matches in the default popup rows.
  /// Enabled by default.
  /// Uses [foldDiacritics] when enabled, preserving original graphemes and labels.
  /// Custom builders, group headers and add-item actions are not restyled.
  /// Custom/remote matches with no literal label match remain unhighlighted.
  final bool highlightMatches;

  /// Overrides the default bold, underlined match emphasis. Unspecified style
  /// properties inherit normal selected/disabled row typography and colors.
  /// Only used when [highlightMatches] is true.
  final TextStyle? matchHighlightStyle;

  /// Delay before starting a remote request after the query changes.
  final Duration debounce;

  /// Receives errors from the current loader request after error UI is updated.
  final void Function(Object error, StackTrace stackTrace)? onError;
}
