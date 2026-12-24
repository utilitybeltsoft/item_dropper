import 'package:flutter/foundation.dart';

import '../common/item_dropper_item.dart';
import '../common/item_dropper_localizations.dart';
import '../common/keyboard_navigation_manager.dart';
import '../utils/item_dropper_selection_handler.dart';
import 'multi_select_chip_focus_node_controller.dart';
import 'multi_select_highlight_policy.dart';
import 'multi_select_interaction_controller.dart';
import 'multi_select_selection_manager.dart';

/// Live data and effects supplied by the owning multi-select State.
abstract interface class MultiSelectSelectionCoordinatorHost<T> {
  List<ItemDropperRow<T>> get coordinatorFilteredItems;
  bool get coordinatorHasRemoteSource;
  ItemDropperLocalizations get coordinatorLocalizations;
  ItemDropperItem<T>? Function(String)? get coordinatorAddItem;
  void coordinatorRebuild(VoidCallback update);
  void coordinatorNotifySelection(List<ItemDropperItem<T>> items);
  void coordinatorAnnounce(String message);
  void coordinatorMeasureField();
}

/// Owns selection transactions, parent synchronization, announcements and
/// selection-dependent actions. It retains no widget State or BuildContext.
class MultiSelectSelectionCoordinator<T> {
  MultiSelectSelectionCoordinator({
    required this.manager,
    required this.interaction,
    required this.keyboard,
    required this.chipNodes,
    required this.highlights,
    required this.host,
  });

  final MultiSelectSelectionManager<T> manager;
  final MultiSelectInteractionController<T> interaction;
  final KeyboardNavigationManager<T> keyboard;
  final MultiSelectChipFocusNodeController chipNodes;
  final MultiSelectHighlightPolicy highlights;
  final MultiSelectSelectionCoordinatorHost<T> host;

  List<ItemDropperRow<T>> get filteredItems => host.coordinatorFilteredItems;
  bool get hasRemoteSource => host.coordinatorHasRemoteSource;
  ItemDropperLocalizations get localizations => host.coordinatorLocalizations;

  void initialize(List<ItemDropperItem<T>> items) {
    manager.syncItems(items);
    interaction.focus.updateSelectedItems(manager.selected);
    chipNodes.retainKeys(multiSelectChipKeys(manager.selected));
  }

  /// Applies parent changes before the build that follows didUpdateWidget.
  void syncParent({
    required List<ItemDropperItem<T>>? items,
    required bool shouldSync,
    required int? maximum,
    required bool maximumChanged,
  }) {
    if (maximumChanged) {
      manager.maxSelected = maximum;
      keyboard.clearHighlights();
    }
    final desired = items ?? <ItemDropperItem<T>>[];
    if (shouldSync && !listEquals(manager.selected, desired)) {
      manager.syncItems(desired);
    }
    interaction.focus.updateSelectedItems(manager.selected);
    chipNodes.retainKeys(multiSelectChipKeys(manager.selected));
  }

  void _change(VoidCallback update, {VoidCallback? after}) {
    if (!interaction.isAlive) return;
    // Keep the notification with its update when nested changes are queued.
    host.coordinatorRebuild(() {
      if (!interaction.isAlive) return;
      update();
      if (!interaction.isAlive) return;
      host.coordinatorNotifySelection(manager.selected);
      if (interaction.isAlive) after?.call();
    });
  }

  void update(VoidCallback update) {
    final keyboardActive = highlights.isKeyboardActive(
      keyboard.keyboardHighlightIndex,
    );
    final hover = keyboard.hoverIndex;
    _change(
      () {
        update();
        interaction.focus.updateSelectedItems(manager.selected);
        chipNodes.retainKeys(multiSelectChipKeys(manager.selected));
        final result = highlights.afterSelectionChange(
          wasKeyboardActive: keyboardActive,
          previousHoverIndex: hover,
          remainingFilteredItemCount: filteredItems.length,
        );
        if (result.clearHighlights) {
          keyboard.clearHighlights();
        } else if (result.hoverIndex != null) {
          keyboard.hoverIndex = result.hoverIndex!;
        }
        if (result.hideOverlay && !hasRemoteSource) interaction.hide();
      },
      after: () {
        interaction.focus.restoreFocusIfNeeded();
        host.coordinatorMeasureField();
      },
    );
  }

  void toggle(ItemDropperRow<T> item) {
    if (!interaction.canInteract ||
        item is ItemDropperGroupHeader ||
        !item.isEnabled) {
      return;
    }
    // Check before onAddItem can create an item in the caller's data source.
    final selected = item is ItemDropperItem<T> && manager.isSelected(item);
    if (manager.isMaxReached() && !selected) {
      interaction.hide();
      return;
    }
    final handledAdd = ItemDropperSelectionHandler.handleAddItemIfNeeded<T>(
      item: item,
      onAddItem: host.coordinatorAddItem,
      localizations: localizations,
      onItemCreated: (created) => update(() => _addItem(created)),
    );
    if (handledAdd || item is! ItemDropperItem<T>) return;
    interaction.focus.gainFocus();
    update(() {
      if (selected) {
        _removeItem(item);
      } else {
        _addItem(item);
      }
      keyboard.clearHighlights();
    });
  }

  void _addItem(ItemDropperItem<T> item) {
    // onAddItem can return a value that is already selected.
    if (!manager.addItem(item)) {
      interaction.clearSearch();
      return;
    }
    final loc = localizations;
    host.coordinatorAnnounce(loc.formatItemSelected(item.label));
    if (manager.isMaxReached()) {
      interaction.reachedLimit();
      interaction.clearSearch();
      if (manager.maxSelected != null) {
        host.coordinatorAnnounce(
          loc.formatMaxSelectionReached(manager.maxSelected!),
        );
      }
    } else {
      interaction.focus.gainFocus();
      interaction.clearSearch();
    }
  }

  void _removeItem(ItemDropperItem<T> item) {
    final wasAtLimit = manager.isMaxReached();
    manager.removeItem(item.value);
    if (wasAtLimit &&
        manager.isBelowMax() &&
        interaction.focus.isFocused &&
        !interaction.overlay.isShowing &&
        filteredItems.isNotEmpty) {
      interaction.show();
    }
  }

  void removeChip(ItemDropperItem<T> item) {
    if (!interaction.canInteract) return;
    interaction.focus.gainFocus();
    host.coordinatorAnnounce(localizations.formatItemRemoved(item.label));
    _change(
      () {
        manager.removeItem(item.value);
        keyboard.clearHighlights();
      },
      after: () {
        interaction.focus.restoreFocusIfNeeded();
        if (interaction.focus.isFocused &&
            manager.isBelowMax() &&
            !interaction.overlay.isShowing &&
            filteredItems.isNotEmpty) {
          interaction.show();
        }
      },
    );
  }

  void removeDeletedItem(ItemDropperItem<T> item) {
    if (manager.isSelected(item)) {
      update(() => manager.removeItem(item.value));
    }
  }

  void submit() {
    if (!interaction.canInteract) return;
    final item = ItemDropperSelectionHandler.submitCandidate(
      items: filteredItems,
      highlightedIndex: keyboard.keyboardHighlightIndex,
    );
    if (item == null) return;
    interaction.focus.gainFocus();
    toggle(item);
  }

  void clearFromController() {
    if (!interaction.canInteract) return;
    if (manager.selectedCount > 0) {
      update(() {
        manager.clear();
        interaction.clearSearch();
        keyboard.clearHighlights();
      });
    } else {
      interaction.clearSearch();
      host.coordinatorRebuild(keyboard.clearHighlights);
    }
  }

  void clearPressed() {
    host.coordinatorRebuild(keyboard.clearHighlights);
    if (interaction.text.text.isNotEmpty) {
      interaction.clearSearch();
    } else if (manager.selectedCount > 0) {
      update(manager.clear);
    }
  }
}
