import 'package:item_dropper/src/common/after_frame.dart';
import 'package:flutter/widgets.dart';

import 'item_dropper_localizations.dart';
import 'item_dropper_search.dart';
import 'item_dropper_search_controller.dart';

/// Connects remote search to a dropdown's live focus, filter and popup state.
/// Both selection modes use the same refresh guards and message priority.
class ItemDropperSearchLifecycle<T> {
  ItemDropperSearchLifecycle({
    required this.canInteract,
    required this.isFocused,
    required this.isShowing,
    required this.clearHighlights,
    required this.show,
    required this.rebuild,
  }) {
    controller = ItemDropperSearchController<T>(onChanged: _resultsChanged);
  }

  final bool Function() canInteract;
  final bool Function() isFocused;
  final bool Function() isShowing;
  final VoidCallback clearHighlights;
  final VoidCallback show;
  final VoidCallback rebuild;
  late final ItemDropperSearchController<T> controller;
  bool _disposed = false;
  bool get _active => !_disposed && canInteract();

  /// Called on every parent update, including updates with unchanged settings.
  void updatePolicy(ItemDropperSearch<T>? search) {
    if (_disposed) return;
    if (!controller.updatePolicy(search)) return;
    afterFrame(() => _active && (isFocused() || isShowing()), () {
      show();
      rebuild();
    });
  }

  void _resultsChanged() {
    if (!_active) return;
    clearHighlights();
    if (isFocused()) show();
    rebuild();
  }

  String? popupMessage({
    required ItemDropperLocalizations localizations,
    required bool isEmpty,
    bool isAtLimit = false,
  }) {
    if (isAtLimit) return localizations.maxItemsReachedOverlay;
    if (controller.isLoading) return localizations.searchLoading;
    if (controller.error != null) return localizations.searchError;
    if (isEmpty) return localizations.noResultsFound;
    return null;
  }

  void retry() => controller.retry();

  void dispose() {
    _disposed = true;
    controller.dispose();
  }
}
