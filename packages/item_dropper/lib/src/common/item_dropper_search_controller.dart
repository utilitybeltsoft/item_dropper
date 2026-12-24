import 'dart:async';

import 'package:flutter/foundation.dart';

import 'item_dropper_item.dart';
import 'item_dropper_search.dart';

/// Owns debouncing and request identity; it never retains a widget State.
class ItemDropperSearchController<T> {
  ItemDropperSearchController({required this.onChanged});
  final VoidCallback onChanged;
  Timer? _timer;
  int _generation = 0;
  bool _disposed = false;
  ItemDropperSearch<T>? _policy;
  String? _query;
  bool isLoading = false;
  Object? error;
  bool hasRemoteSource = false;
  List<ItemDropperRow<T>> items = const [];

  /// The active remote source replaces seed choices even when empty/pending.
  List<ItemDropperRow<T>> sourceItems(List<ItemDropperRow<T>> seed) =>
      hasRemoteSource ? items : seed;

  /// A cancelled request can leave a snapshot, but it cannot validate a draft.
  bool hasResultsFor(String draft) =>
      hasRemoteSource && !isLoading && error == null && _query == draft.trim();

  Object? _sourceIdentity(ItemDropperSearch<T>? policy) =>
      policy?.load == null ? null : policy!.sourceKey ?? policy.load;

  /// Apply current policy options without discarding a request for the same
  /// source. Returns whether the remote source changed and needs an open-popup
  /// refresh. Local matching/presentation changes never invalidate remote data.
  bool updatePolicy(ItemDropperSearch<T>? policy) {
    if (_disposed) return false;
    final sourceChanged = _sourceIdentity(_policy) != _sourceIdentity(policy);
    final debounceChanged = _policy?.debounce != policy?.debounce;
    _policy = policy;
    if (sourceChanged) {
      reset();
      return true;
    }
    // A debounce change only reschedules work that has not started. Completed
    // results and in-flight transport requests remain valid for this source.
    if (debounceChanged && _timer?.isActive == true && _query != null) {
      _timer!.cancel();
      final generation = ++_generation;
      final query = _query!;
      _timer = Timer(policy!.debounce, () => _load(query, generation));
    }
    return false;
  }

  /// Update synchronously on an input/open event. The caller renders loading
  /// immediately; only asynchronous completion invokes [onChanged].
  void request(String query, ItemDropperSearch<T>? policy) {
    if (_disposed) return;
    updatePolicy(policy);
    query = query.trim();
    if (_query == query) return;
    _timer?.cancel();
    final generation = ++_generation;
    _query = query;
    error = null;
    if (policy?.load == null) {
      isLoading = false;
      hasRemoteSource = false;
      items = const [];
      return;
    }
    hasRemoteSource = true;
    items = const [];
    isLoading = true;
    _timer = Timer(policy!.debounce, () => _load(query, generation));
  }

  /// Retries the most recent remote query after it failed.
  void retry() {
    final query = _query;
    final policy = _policy;
    if (_disposed || error == null || query == null || policy == null) {
      return;
    }
    if (policy.load == null) return;
    _timer?.cancel();
    final generation = ++_generation;
    error = null;
    isLoading = true;
    items = const [];
    _timer = Timer(policy.debounce, () => _load(query, generation));
    onChanged();
  }

  Future<void> _load(String query, int generation) async {
    if (_disposed || generation != _generation) return;
    final policy = _policy!;
    List<ItemDropperRow<T>> result;
    try {
      result = await policy.load!(query);
    } catch (failure, stack) {
      if (_disposed || generation != _generation) return;
      isLoading = false;
      error = failure;
      onChanged();
      if (!_disposed && generation == _generation) {
        _policy?.onError?.call(failure, stack);
      }
      return;
    }
    if (_disposed || generation != _generation) return;
    items = List.unmodifiable(result);
    isLoading = false;
    onChanged();
  }

  /// Invalidate pending work. Transport cancellation remains the loader's job.
  void cancel() {
    _timer?.cancel();
    ++_generation;
    _query = null;
    isLoading = false;
    error = null;
  }

  void reset() {
    cancel();
    hasRemoteSource = false;
    items = const [];
  }

  /// Apply a confirmed deletion to the active result snapshot. Do not let an
  /// older in-flight request reinsert the item. If a query was still debouncing,
  /// restart it so the results match the text currently shown in the field.
  void removeItem(T value) {
    if (!hasRemoteSource) return;
    final hadPendingQuery = _timer?.isActive == true;
    _timer?.cancel();
    ++_generation;
    isLoading = false;
    error = null;
    items = List.unmodifiable(
      items.where(
        (item) =>
            item is! ItemDropperItem<T> ||
            item is ItemDropperGroupHeader ||
            (item is! ItemDropperAddAction && item.value != value),
      ),
    );
    final query = _query;
    final policy = _policy;
    if (hadPendingQuery && query != null && policy?.load != null) {
      final generation = _generation;
      hasRemoteSource = true;
      items = const [];
      isLoading = true;
      _timer = Timer(policy!.debounce, () => _load(query, generation));
    }
  }

  void dispose() {
    cancel();
    _disposed = true;
  }
}
