import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../common/item_dropper_item.dart';
import '../common/keyboard_navigation_manager.dart';
import 'multi_select_focus_manager.dart';
import 'multi_select_selection_manager.dart';

/// Routes chip traversal before delegating popup navigation to the shared manager.
class MultiSelectKeyRouter<T> {
  const MultiSelectKeyRouter({
    required this.focus,
    required this.selection,
    required this.text,
    required this.keyboard,
    required this.scrollController,
    required this.items,
    required this.rowHeight,
    required this.isMounted,
    required this.isDropdownOpen,
  });
  final MultiSelectFocusManager<T> focus;
  final MultiSelectSelectionManager<T> selection;
  final TextEditingController text;
  final KeyboardNavigationManager<T> keyboard;
  final ScrollController scrollController;
  final List<ItemDropperRow<T>> Function() items;
  final double Function() rowHeight;
  final bool Function() isMounted;
  final bool Function() isDropdownOpen;

  KeyEventResult handle(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!focus.isTextFieldFocused) {
      final result = focus.handleKeyEvent(event);
      if (result == KeyEventResult.handled) return result;
    }
    if (focus.isTextFieldFocused && selection.selectedCount > 0) {
      final cursor = text.selection.baseOffset;
      if (event.logicalKey == focus.previousChipKey && cursor == 0) {
        focus.focusChip(selection.selectedCount - 1);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == focus.nextChipKey && cursor == text.text.length) {
        focus.focusChip(0);
        return KeyEventResult.handled;
      }
    }
    return keyboard.handleKeyEvent(
      event: event,
      filteredItems: items(),
      scrollController: scrollController,
      isMounted: isMounted,
      isDropdownOpen: isDropdownOpen(),
      itemHeight: rowHeight(),
      editingValue: text.value,
    );
  }
}
