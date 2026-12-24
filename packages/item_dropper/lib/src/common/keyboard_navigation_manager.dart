import 'package:item_dropper/src/common/after_frame.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'item_dropper_common.dart';

/// Manages keyboard navigation state, event dispatch, and scroll side effects.
///
/// Pure key/index decisions live in [ItemDropperKeyboardNavigation]. This
/// manager stores the current highlight/hover state, invokes callbacks, and
/// keeps the highlighted row in view.
///
/// Example usage:
/// ```dart
/// final manager = KeyboardNavigationManager(
///   onRequestRebuild: () => setState(() {}),
///   onEscape: () => _focusNode.unfocus(),
/// );
///
/// // In initState:
/// _focusNode.onKeyEvent = manager.handleKeyEvent;
///
/// // Access state:
/// final highlightedIndex = manager.keyboardHighlightIndex;
/// ```
class KeyboardNavigationManager<T> {
  /// Current keyboard-highlighted item index (-1 if none)
  int _keyboardHighlightIndex = ItemDropperConstants.kNoHighlight;

  /// Current hover-highlighted item index (-1 if none)
  ///
  /// Can be read and written by external code to track mouse hover state.
  int _hoverIndex = ItemDropperConstants.kNoHighlight;
  final Map<int, ValueNotifier<bool>> _hoverRows = {};
  int _hoverRetentionGeneration = 0;

  int get hoverIndex => _hoverIndex;
  set hoverIndex(int value) {
    if (_hoverIndex == value) return;
    _hoverRows[_hoverIndex]?.value = false;
    _hoverIndex = value;
    if (value != ItemDropperConstants.kNoHighlight) {
      _hoverRows.putIfAbsent(value, () => ValueNotifier(false)).value = true;
    }
  }

  ValueListenable<bool> hoverListenable(int index) =>
      _hoverRows.putIfAbsent(index, () => ValueNotifier(index == _hoverIndex));

  /// Disposes row notifiers after widgets for rows outside [visibleIndices]
  /// have had a frame to detach their listeners.
  void retainHoverRows(Set<int> visibleIndices) {
    // A row can return before an earlier cleanup runs.
    final generation = ++_hoverRetentionGeneration;
    if (_hoverRows.keys.every(visibleIndices.contains)) return;

    final retainedIndices = Set<int>.of(visibleIndices);
    // Reuse the current frame during build, or request one between frames.
    WidgetsBinding.instance.ensureVisualUpdate();
    afterFrame(() => generation == _hoverRetentionGeneration, () {
      if (!retainedIndices.contains(_hoverIndex)) {
        hoverIndex = ItemDropperConstants.kNoHighlight;
      }
      final removedIndices = _hoverRows.keys
          .where((index) => !retainedIndices.contains(index))
          .toList();
      for (final index in removedIndices) {
        _hoverRows.remove(index)?.dispose();
      }
    });
  }

  void clearHoverIndex(int index) {
    if (_hoverIndex == index) {
      hoverIndex = ItemDropperConstants.kNoHighlight;
    }
  }

  void dispose() {
    ++_hoverRetentionGeneration;
    for (final notifier in _hoverRows.values) {
      notifier.dispose();
    }
    _hoverRows.clear();
  }

  /// Callback to trigger widget rebuild
  final VoidCallback onRequestRebuild;

  /// Callback when Escape key is pressed
  final VoidCallback onEscape;

  /// Callback when Space or Enter is pressed (for opening dropdown)
  final VoidCallback? onOpenDropdown;

  KeyboardNavigationManager({
    required this.onRequestRebuild,
    required this.onEscape,
    this.onOpenDropdown,
  });

  /// Current keyboard highlight index (read-only)
  int get keyboardHighlightIndex => _keyboardHighlightIndex;

  /// Handles keyboard events (Arrow keys, Escape, Space, Enter)
  ///
  /// Returns [KeyEventResult.handled] if the key was processed,
  /// [KeyEventResult.ignored] otherwise.
  /// [itemHeight] is the effective rendered row height supplied by the dropdown.
  /// [isMounted] is checked when deferred scrolling runs, not when queued.
  /// When [editingValue] is supplied, Space/Enter can open a closed dropdown
  /// only for empty text or a cursor at the start. Otherwise the text field
  /// receives the event normally. Omit it for non-text-field callers.
  KeyEventResult handleKeyEvent({
    required KeyEvent event,
    required List<ItemDropperRow<T>> filteredItems,
    required ScrollController scrollController,
    required bool Function() isMounted,
    double? itemHeight,
    required bool isDropdownOpen,
    TextEditingValue? editingValue,
  }) {
    // Handle both KeyDownEvent (initial press) and KeyRepeatEvent (auto-repeat when held)
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    if (editingValue != null &&
        ItemDropperKeyboardNavigation.isOpenDropdownKey(event.logicalKey) &&
        !ItemDropperKeyboardNavigation.shouldOpenDropdownOnKey(
          logicalKey: event.logicalKey,
          isDropdownOpen: isDropdownOpen,
          text: editingValue.text,
          selection: editingValue.selection,
        )) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      handleArrowDown(
        filteredItems: filteredItems,
        scrollController: scrollController,
        isMounted: isMounted,
        itemHeight: itemHeight,
      );
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      handleArrowUp(
        filteredItems: filteredItems,
        scrollController: scrollController,
        isMounted: isMounted,
        itemHeight: itemHeight,
      );
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.escape) {
      onEscape();
      return KeyEventResult.handled;
    } else if (ItemDropperKeyboardNavigation.isOpenDropdownKey(
          event.logicalKey,
        ) &&
        !isDropdownOpen &&
        onOpenDropdown != null) {
      // Space or Enter to open dropdown when closed
      onOpenDropdown!();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  /// Handles arrow down key press
  void handleArrowDown({
    required List<ItemDropperRow<T>> filteredItems,
    required ScrollController scrollController,
    required bool Function() isMounted,
    double? itemHeight,
  }) {
    _keyboardHighlightIndex =
        ItemDropperKeyboardNavigation.nextIndexForArrowDown<T>(
          currentIndex: _keyboardHighlightIndex,
          hoverIndex: hoverIndex,
          items: filteredItems,
        );

    _afterHighlightChanged(
      scrollController: scrollController,
      isMounted: isMounted,
      itemHeight: itemHeight,
    );
  }

  /// Handles arrow up key press
  void handleArrowUp({
    required List<ItemDropperRow<T>> filteredItems,
    required ScrollController scrollController,
    required bool Function() isMounted,
    double? itemHeight,
  }) {
    _keyboardHighlightIndex =
        ItemDropperKeyboardNavigation.nextIndexForArrowUp<T>(
          currentIndex: _keyboardHighlightIndex,
          hoverIndex: hoverIndex,
          items: filteredItems,
        );

    _afterHighlightChanged(
      scrollController: scrollController,
      isMounted: isMounted,
      itemHeight: itemHeight,
    );
  }

  void _afterHighlightChanged({
    required ScrollController scrollController,
    required bool Function() isMounted,
    double? itemHeight,
  }) {
    hoverIndex = ItemDropperConstants.kNoHighlight;
    onRequestRebuild();
    _scrollToHighlight(
      scrollController: scrollController,
      isMounted: isMounted,
      itemHeight: itemHeight,
    );
  }

  void _scrollToHighlight({
    required ScrollController scrollController,
    required bool Function() isMounted,
    double? itemHeight,
  }) {
    if (_keyboardHighlightIndex < 0) return;
    final effectiveItemHeight =
        ItemDropperLayoutUtils.calculateEffectiveItemHeight(
          itemHeight: itemHeight,
          popupTextStyle: null,
        );

    afterFrame(isMounted, () {
      if (scrollController.hasClients &&
          scrollController.position.hasContentDimensions) {
        final double itemTop = _keyboardHighlightIndex * effectiveItemHeight;
        final double itemBottom = itemTop + effectiveItemHeight;
        final double viewportStart = scrollController.offset;
        final double viewportEnd =
            viewportStart + scrollController.position.viewportDimension;

        if (itemTop < viewportStart) {
          scrollController.animateTo(
            itemTop,
            duration: ItemDropperConstants.kScrollAnimationDuration,
            curve: Curves.easeInOut,
          );
        } else if (itemBottom > viewportEnd) {
          scrollController.animateTo(
            itemBottom - scrollController.position.viewportDimension,
            duration: ItemDropperConstants.kScrollAnimationDuration,
            curve: Curves.easeInOut,
          );
        }
      }
    });
  }

  /// Clears both keyboard and hover highlights
  void clearHighlights() {
    _keyboardHighlightIndex = ItemDropperConstants.kNoHighlight;
    hoverIndex = ItemDropperConstants.kNoHighlight;
  }
}
