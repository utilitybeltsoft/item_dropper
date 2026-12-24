import 'package:material_ui/material_ui.dart';

import 'item_dropper_controller.dart';
import 'item_dropper_field_configuration.dart';
import 'item_dropper_item.dart';
import 'item_dropper_localizations.dart';
import 'item_dropper_search.dart';
import 'item_dropper_sizing.dart';
import 'item_dropper_style.dart';
import 'item_dropper_test_hooks.dart';
import 'item_dropper_typing_mode.dart';

/// Shared immutable configuration for single- and multi-select dropdowns.
/// Concrete widgets keep their specialized selection APIs and forward common
/// constructor parameters here, so fields, documentation and defaults live once.
abstract class ItemDropperBase<T> extends StatefulWidget {
  const ItemDropperBase({
    super.key,
    required this.items,
    this.search,
    this.hintText,
    this.popupItemBuilder,
    this.popupAddItemBuilder,
    this.popupGroupHeaderBuilder,
    this.sizing = const ItemDropperSizing(),
    this.style = const ItemDropperStyle(),
    this.enabled = true,
    this.isSelectionControlled = false,
    this.typingMode = ItemDropperTypingMode.automatic,
    this.onAddItem,
    this.onDeleteItem,
    this.inputKey,
    this.showDropdownPositionIcon = true,
    this.showClearButton = true,
    this.localizations,
    this.controller,
    this.onSearchChanged,
    this.testHooks,
  });

  /// The items to display in the dropdown (required).
  final List<ItemDropperRow<T>> items;

  /// Optional custom matching, ranking, grouping, and async search behavior.
  final ItemDropperSearch<T>? search;

  /// Hint/placeholder text for input field (if null, no hint).
  final String? hintText;

  /// Optional custom builder for value-bearing choice rows.
  /// Headers and add actions use their separate builders or default rendering.
  /// This builder can safely read the item value.
  final Widget Function(BuildContext, ItemDropperItem<T>, bool)?
  popupItemBuilder;

  /// Optional custom builder for the add action shown when [onAddItem] is set.
  /// Receives the original search text and localized label, without an item value.
  /// The dropdown supplies tap, keyboard and accessibility behavior around it.
  /// Null uses default action rendering, independently of [popupItemBuilder].
  final Widget Function(BuildContext, ItemDropperAddAction)?
  popupAddItemBuilder;

  /// Optional rendering for value-free group labels. Null uses default headers.
  final Widget Function(BuildContext, ItemDropperGroupHeader)?
  popupGroupHeaderBuilder;

  /// Field and row sizing shared by single- and multi-select.
  final ItemDropperSizing sizing;

  /// Visual styling shared by single- and multi-select.
  final ItemDropperStyle style;

  /// Whether the dropdown is enabled (defaults to true).
  final bool enabled;

  /// Whether parent selection values are authoritative on every rebuild.
  /// Defaults to false: supplied selections initialize the field, and later
  /// updates preserve the user's selection. Set true for parent-driven updates,
  /// including clearing with null (Single) or null/empty (Multi).
  /// Debug builds warn once when an uncontrolled parent update is ignored;
  /// unchanged values and echoes of the current user selection do not warn.
  final bool isSelectionControlled;

  /// Choose automatic platform behavior, browse-only, immediate typing, or a
  /// search button.
  final ItemDropperTypingMode typingMode;

  /// Accept or cancel creation from search text (optional).
  /// Return an item to accept and select it, or null to cancel.
  /// The returned item need not already be in [items]; the dropdown never
  /// inserts it into the caller-owned list. Store it in your data source if
  /// it should be available as a choice in subsequent searches.
  final ItemDropperItem<T>? Function(String searchText)? onAddItem;

  /// Callback requesting removal of a confirmed item from the data source.
  /// Deletion is offered only when this callback is supplied and the row has
  /// [ItemDropperItem.isDeletable] set to true. Invoked after confirming a
  /// right-click or long-press on that row.
  /// The parent removes the item from [items]. Deleting an item also
  /// removes it from the selection and reports the updated selection.
  final void Function(ItemDropperItem<T> item)? onDeleteItem;

  /// Optional GlobalKey for the input field.
  ///
  /// If provided, allows external access to the input field for:
  /// - Programmatic focus control
  /// - Integration with form libraries
  /// - Testing and widget finding
  /// - Layout measurement and positioning
  ///
  /// If not provided, an internal key is used automatically.
  ///
  /// Example usage:
  /// ```dart
  /// final key = GlobalKey();
  /// SingleItemDropper(
  ///   inputKey: key,
  ///   // ... other parameters
  /// );
  /// // Later, access the input field:
  /// final context = key.currentContext;
  /// ```
  final GlobalKey? inputKey;

  /// Whether to show the dropdown position icon (arrow up/down).
  /// When true, displays an arrow icon that toggles the dropdown visibility.
  /// Defaults to true.
  final bool showDropdownPositionIcon;

  /// Whether to show the field's clear (X) button. Defaults to true.
  /// Single-select clears the selection. Multi-select clears non-empty search
  /// text first; otherwise it clears the selection. Source items are retained.
  /// Clearing and removing selected chips do not invoke [onDeleteItem].
  final bool showClearButton;

  /// Localization strings for user-facing text (optional).
  /// If not provided, uses default English strings.
  final ItemDropperLocalizations? localizations;

  /// Optional external open/close/focus/clear commands. Owned by the caller.
  final ItemDropperController? controller;

  /// Reports raw user-entered search text, without debouncing. Programmatic
  /// selection, parent updates and controller commands do not invoke this.
  /// Use `search.load` for package-managed remote loading and feedback.
  final ValueChanged<String>? onSearchChanged;

  /// Optional collaborator hooks for app-level widget tests.
  final ItemDropperTestHooks<T>? testHooks;

  /// Narrow immutable field inputs shared with the single/multi field widgets.
  ItemDropperFieldConfiguration get fieldConfiguration =>
      ItemDropperFieldConfiguration(
        sizing: sizing,
        style: style,
        enabled: enabled,
        hintText: hintText,
        localizations: localizations,
        showDropdownPositionIcon: showDropdownPositionIcon,
        showClearButton: showClearButton,
      );

  /// Effective typing behavior after applying the platform default.
  ItemDropperTypingMode get resolvedTypingMode =>
      resolveItemDropperTypingMode(typingMode: typingMode);
}
