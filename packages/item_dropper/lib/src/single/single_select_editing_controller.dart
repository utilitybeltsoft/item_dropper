import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_item.dart';

/// Owns single-select text, draft state and selection validation.
class SingleSelectEditingController<T> {
  SingleSelectEditingController({
    ItemDropperItem<T>? selectedItem,
    required this.onChanged,
  }) : _selectedItem = selectedItem,
       textController = TextEditingController(text: selectedItem?.label ?? '');

  final TextEditingController textController;
  final ValueChanged<ItemDropperItem<T>?> onChanged;
  ItemDropperItem<T>? _selectedItem;
  ItemDropperItem<T>? get selectedItem => _selectedItem;
  bool isUserEditing = false;

  void select(ItemDropperItem<T>? item) {
    if (selectedItem == item) return;
    _selectedItem = item;
    onChanged(item);
  }

  /// Explicit choices bypass validation of text typed or erased by the user.
  void choose(ItemDropperItem<T> item) {
    textController.text = item.label;
    textController.selection = const TextSelection.collapsed(offset: 0);
    select(item);
    isUserEditing = false;
  }

  /// End the draft and clear the selection without matching a label.
  void clear() {
    isUserEditing = false;
    textController.clear();
    select(null);
  }

  /// Discards the current draft and restores the committed selection label.
  void cancelEditing() {
    isUserEditing = false;
    final label = selectedItem?.label ?? '';
    textController.value = TextEditingValue(
      text: label,
      selection: TextSelection.collapsed(offset: label.length),
    );
  }

  /// Synchronize a changed parent value without notifying the parent again.
  /// Returns whether the visible text changed, so its owner can reset scrolling.
  bool syncSelection(ItemDropperItem<T>? item) {
    final selectionChanged = _selectedItem != item;
    _selectedItem = item;
    if (isUserEditing && !selectionChanged) return false;
    isUserEditing = false;
    final label = item?.label ?? '';
    if (textController.text == label) return false;
    textController.text = label;
    textController.selection = TextSelection.collapsed(offset: label.length);
    return true;
  }

  /// Empty drafts and the committed label can be resolved without a lookup.
  bool get needsLabelLookup {
    final draft = textController.text.trim();
    return isUserEditing &&
        draft.isNotEmpty &&
        draft.toLowerCase() != selectedItem?.label.trim().toLowerCase();
  }

  void validateInput(String input, List<ItemDropperRow<T>> items) {
    final trimmed = input.trim().toLowerCase();
    if (trimmed.isEmpty) {
      clear();
      return;
    }
    final current = selectedItem;
    // Retain an explicit choice when multiple items have the same label.
    if (current != null && current.label.trim().toLowerCase() == trimmed) {
      if (!isUserEditing && textController.text != current.label) {
        choose(current);
      }
      return;
    }
    ItemDropperItem<T>? match;
    for (final item in items) {
      if (item is ItemDropperItem<T> &&
          item is! ItemDropperGroupHeader &&
          item is! ItemDropperAddAction &&
          item.isEnabled &&
          item.label.trim().toLowerCase() == trimmed) {
        match = item;
        break;
      }
    }
    if (match != null && !isUserEditing) {
      choose(match);
    } else if (selectedItem != null && !isUserEditing) {
      // Unmatched draft text does not replace a committed choice on blur.
      cancelEditing();
    } else if (selectedItem == null && !isUserEditing) {
      textController.clear();
    }
  }

  void dispose() => textController.dispose();
}
