import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../common/item_dropper_item.dart';

/// The current keyboard navigation target in a multi-select field.
sealed class MultiSelectFocusTarget {
  const MultiSelectFocusTarget();
}

/// The editable text field is the current navigation target.
final class TextFieldMultiSelectFocusTarget extends MultiSelectFocusTarget {
  const TextFieldMultiSelectFocusTarget();
}

/// A selected chip is the current navigation target.
final class ChipMultiSelectFocusTarget extends MultiSelectFocusTarget {
  const ChipMultiSelectFocusTarget(this.index) : assert(index >= 0);

  final int index;

  @override
  bool operator ==(Object other) =>
      other is ChipMultiSelectFocusTarget && other.index == index;

  @override
  int get hashCode => index.hashCode;
}

/// Unified manager for focus state in multi-select dropdown.
/// Handles both TextField focus and chip focus navigation.
class MultiSelectFocusManager<T> {
  final FocusNode focusNode;
  final VoidCallback onFocusVisualStateChanged;
  final VoidCallback? onFocusChanged;

  // TextField focus state
  bool _manualFocusState = false;
  bool _disposed = false;

  // Chip focus state
  MultiSelectFocusTarget? _focusTarget =
      const TextFieldMultiSelectFocusTarget();

  /// List of selected items (for determining chip count)
  List<ItemDropperItem<T>> _selectedItems = [];

  /// Callback to remove a chip
  final void Function(ItemDropperItem<T> item)? onRemoveChip;

  /// Direction for physical Left/Right chip traversal. Defaults to LTR for
  /// standalone users; the dropdown updates this from its inherited direction.
  TextDirection textDirection = TextDirection.ltr;

  LogicalKeyboardKey get previousChipKey => textDirection == TextDirection.ltr
      ? LogicalKeyboardKey.arrowLeft
      : LogicalKeyboardKey.arrowRight;
  LogicalKeyboardKey get nextChipKey => textDirection == TextDirection.ltr
      ? LogicalKeyboardKey.arrowRight
      : LogicalKeyboardKey.arrowLeft;

  MultiSelectFocusManager({
    required this.focusNode,
    required this.onFocusVisualStateChanged,
    this.onFocusChanged,
    this.onRemoveChip,
  }) {
    focusNode.addListener(_handleFocusChange);
  }

  // ============================================================================
  // TextField Focus Management
  // ============================================================================

  /// Whether the widget is manually focused (controlled by user interactions)
  bool get isFocused => _manualFocusState;

  /// Request focus and set manual focus state
  void gainFocus() {
    if (_manualFocusState) return;
    _gainFocus(_focusTarget ?? const TextFieldMultiSelectFocusTarget());
  }

  /// Explicitly return to the editor, even when a chip already has focus.
  void gainTextFieldFocus() =>
      _gainFocus(const TextFieldMultiSelectFocusTarget());

  void _gainFocus(MultiSelectFocusTarget target) {
    final changed = !_manualFocusState || _focusTarget != target;
    _manualFocusState = true;
    _focusTarget = target;
    focusNode.requestFocus();
    if (changed) onFocusVisualStateChanged();
  }

  /// Clear manual focus state and unfocus
  void loseFocus() {
    _manualFocusState = false;
    _focusTarget = null;
    onFocusVisualStateChanged();
    focusNode.unfocus();
  }

  /// Restore focus if manual state indicates we should be focused
  /// Called after operations that might cause focus loss (e.g., selection changes)
  void restoreFocusIfNeeded() {
    if (_manualFocusState && !focusNode.hasFocus) {
      focusNode.requestFocus();
    }
  }

  /// Handle focus change events from FocusNode
  void _handleFocusChange() {
    if (_disposed) return;

    final bool flutterHasFocus = focusNode.hasFocus;

    // Only update manual focus state if Flutter gained focus (user clicked TextField)
    if (flutterHasFocus && !_manualFocusState) {
      _manualFocusState = true;
      onFocusVisualStateChanged();
      onFocusChanged?.call();
      // When TextField gains focus, ensure chip focus reflects this
      _focusTarget = const TextFieldMultiSelectFocusTarget();
    }
    // If Flutter lost focus, clear manual state - no restoration attempts
    else if (!flutterHasFocus && _manualFocusState) {
      _manualFocusState = false;
      _focusTarget = null;
      onFocusVisualStateChanged();
      onFocusChanged?.call();
    }
  }

  // ============================================================================
  // Chip Focus Management
  // ============================================================================

  /// Update selected items list
  void updateSelectedItems(List<ItemDropperItem<T>> items) {
    _selectedItems = items;
    // If focused chip index is out of bounds, reset to TextField
    final target = _focusTarget;
    if (target is ChipMultiSelectFocusTarget && target.index >= items.length) {
      _focusTarget = const TextFieldMultiSelectFocusTarget();
      onFocusChanged?.call();
    }
  }

  /// Current keyboard navigation target, or null when no field/chip is active.
  MultiSelectFocusTarget? get focusTarget => _focusTarget;

  /// Check if TextField is focused
  bool get isTextFieldFocused =>
      _focusTarget is TextFieldMultiSelectFocusTarget;

  /// Check if a chip is focused
  bool isChipFocused(int index) {
    final target = _focusTarget;
    return target is ChipMultiSelectFocusTarget && target.index == index;
  }

  /// Focus a specific chip
  void focusChip(int index) {
    if (index >= 0 && index < _selectedItems.length) {
      _focusTarget = ChipMultiSelectFocusTarget(index);
      onFocusChanged?.call();
      // Request focus for the chip's Focus widget
      // Note: The actual Focus widget will request focus in its onFocusChange callback
    }
  }

  /// Focus TextField
  void focusTextField() {
    _focusTarget = const TextFieldMultiSelectFocusTarget();
    onFocusChanged?.call();
    // Request focus for the TextField
    focusNode.requestFocus();
  }

  /// Handle keyboard events for chip navigation
  KeyEventResult handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final itemCount = _selectedItems.length;

    if (event.logicalKey == previousChipKey) {
      // Move to the previous logical chip or TextField.
      final target = _focusTarget;
      if (target is ChipMultiSelectFocusTarget && target.index > 0) {
        _focusTarget = ChipMultiSelectFocusTarget(target.index - 1);
        onFocusChanged?.call();
        return KeyEventResult.handled;
      } else if (target is ChipMultiSelectFocusTarget && target.index == 0) {
        // Move from first chip to TextField
        focusTextField();
        return KeyEventResult.handled;
      }
      // Already at TextField or no chips
      return KeyEventResult.ignored;
    } else if (event.logicalKey == nextChipKey) {
      // Move to the next logical chip or stay at TextField.
      final target = _focusTarget;
      if (target is TextFieldMultiSelectFocusTarget && itemCount > 0) {
        // Move from TextField to first chip
        _focusTarget = const ChipMultiSelectFocusTarget(0);
        onFocusChanged?.call();
        return KeyEventResult.handled;
      } else if (target is ChipMultiSelectFocusTarget &&
          target.index < itemCount - 1) {
        // Move to next chip
        _focusTarget = ChipMultiSelectFocusTarget(target.index + 1);
        onFocusChanged?.call();
        return KeyEventResult.handled;
      }
      // Already at last chip or no chips
      return KeyEventResult.ignored;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
        event.logicalKey == LogicalKeyboardKey.arrowDown) {
      // Up/Down arrows: move to TextField if chip focused, or ignore if TextField focused
      if (_focusTarget is ChipMultiSelectFocusTarget) {
        _focusTarget = const TextFieldMultiSelectFocusTarget();
        onFocusChanged?.call();
        focusNode.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    } else if (event.logicalKey == LogicalKeyboardKey.delete ||
        event.logicalKey == LogicalKeyboardKey.backspace) {
      final target = _focusTarget;
      if (target is! ChipMultiSelectFocusTarget ||
          target.index >= itemCount ||
          onRemoveChip == null) {
        return KeyEventResult.ignored;
      }
      // Delete/Backspace: remove focused chip
      final focusedIndex = target.index;
      final itemToRemove = _selectedItems[focusedIndex];
      onRemoveChip!(itemToRemove);

      // Adjust focus after removal
      if (itemCount == 1) {
        // Last chip removed, focus TextField
        _focusTarget = const TextFieldMultiSelectFocusTarget();
      } else if (focusedIndex >= itemCount - 1) {
        // Removed last chip, focus previous chip
        _focusTarget = ChipMultiSelectFocusTarget(itemCount - 2);
      }
      // Otherwise stay at same index (which now points to next chip)

      onFocusChanged?.call();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  /// Clear chip focus (return to TextField)
  void clearChipFocus() {
    _focusTarget = const TextFieldMultiSelectFocusTarget();
    onFocusChanged?.call();
  }

  // ============================================================================
  // Cleanup
  // ============================================================================

  /// Clean up resources
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    focusNode.removeListener(_handleFocusChange);
  }
}
