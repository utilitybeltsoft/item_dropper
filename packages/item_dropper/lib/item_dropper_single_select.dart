import 'package:item_dropper/src/common/item_dropper_interaction_host.dart';
import 'package:item_dropper/src/common/item_dropper_state.dart';
import 'package:item_dropper/src/single/single_select_editing_controller.dart';
import 'package:item_dropper/src/single/single_select_interaction_controller.dart';
import 'package:item_dropper/src/single/single_select_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/src/common/item_dropper_common.dart';
import 'package:item_dropper/src/utils/item_dropper_selection_handler.dart';

/// Single-select dropdown widget
/// Allows selecting a single item from a searchable list
class SingleItemDropper<T> extends ItemDropperBase<T> {
  /// The initial selection and subsequent parent updates.
  ///
  /// In controlled mode, changing this value updates the selection without
  /// calling [onChanged]. A null value clears the selection and text.
  /// In uncontrolled mode, it supplies only the initial selection.
  final ItemDropperItem<T>? selectedItem;

  /// Called when the selection changes (required).
  final ItemDropperItemCallback<T> onChanged;

  const SingleItemDropper({
    super.key,
    required super.items,
    super.search,
    this.selectedItem,
    super.isSelectionControlled,
    required this.onChanged,
    super.hintText,
    super.popupItemBuilder,
    super.popupAddItemBuilder,
    super.popupGroupHeaderBuilder,

    super.enabled,
    super.sizing,
    super.style,
    super.typingMode,
    super.onAddItem,
    super.onDeleteItem,
    super.inputKey,

    super.showDropdownPositionIcon,
    super.showClearButton,
    super.localizations,
    super.controller,
    super.onSearchChanged,
    super.testHooks,
  });

  @override
  State<SingleItemDropper<T>> createState() => _SingleItemDropperState<T>();
}

class _SingleItemDropperState<T>
    extends ItemDropperState<T, SingleItemDropper<T>>
    implements SingleSelectInteractionModel<T> {
  @override
  List<ItemDropperRow<T>> get sourceItems => searchItems;

  @override
  Iterable<ItemDropperItem<T>> get parentSelection => [?widget.selectedItem];
  @override
  Iterable<ItemDropperItem<T>> get currentSelection => [?_selected];

  @override
  void handleSearchUpdate() {
    interaction.finishPendingBlur();
    super.handleSearchUpdate();
  }

  // Single-select exposes the text input key separately from its popup anchor.
  @override
  final GlobalKey fieldKey = GlobalKey();

  late final SingleSelectEditingController<T> _editing;
  @override
  late final SingleSelectInteractionController<T> interaction;
  TextEditingController get _controller => _editing.textController;
  ItemDropperItem<T>? get _selected => _editing.selectedItem;
  bool get _isUserEditing => _editing.isUserEditing;

  @override
  List<ItemDropperRow<T>> get filteredItems =>
      filterItems(searchText: _controller.text, isUserEditing: _isUserEditing);

  @override
  void initializeSelectionState() {
    _editing = SingleSelectEditingController<T>(
      selectedItem: widget.selectedItem,
      onChanged: _onSelectedChanged,
    );
    interaction = SingleSelectInteractionController<T>(
      host: this,
      model: this,
      editing: _editing,
      keyboard: keyboardNavigationManager,
    );
  }

  @override
  void clearFromController() {
    if (!widget.enabled) return;
    final wasOpen = isPopupShowing;
    _handleClear();
    if (!wasOpen) remoteSearch.reset();
  }

  void _onSelectedChanged(ItemDropperItem<T>? item) {
    widget.onChanged(item);
    if (item != null) {
      liveRegionManager.announce(localizations.formatItemSelected(item.label));
    }
  }

  ItemDropperRow<T>? _submitCandidate() {
    return ItemDropperSelectionHandler.submitCandidate(
      items: filteredItems,
      highlightedIndex: keyboardNavigationManager.keyboardHighlightIndex,
    );
  }

  void _selectDropdownItem(ItemDropperRow<T> item) {
    if (!widget.enabled || item is ItemDropperGroupHeader || !item.isEnabled) {
      return;
    }

    final handledAdd = ItemDropperSelectionHandler.handleAddItemIfNeeded<T>(
      item: item,
      onAddItem: widget.onAddItem,
      localizations: localizations,
      onItemCreated: _selectCreatedItem,
    );

    if (handledAdd) {
      return;
    }

    if (item is ItemDropperItem<T>) _selectCreatedItem(item);
  }

  void _selectCreatedItem(ItemDropperItem<T> item) {
    _editing.choose(item);
    dismissPopup();
  }

  void _handleSubmit(String value) {
    final candidate = _submitCandidate();
    if (candidate != null) {
      _selectDropdownItem(candidate);
    }
  }

  @override
  void handleEscape() {
    _editing.cancelEditing();
    dismissPopup();
  }

  void _removeDeletedItem(ItemDropperItem<T> item) {
    if (_selected?.value == item.value) _editing.clear();
  }

  @override
  void disposeSelectionResources() {
    interaction.dispose();
    _editing.dispose();
  }

  @override
  bool fieldLayoutChanged(SingleItemDropper<T> oldWidget) =>
      super.fieldLayoutChanged(oldWidget) ||
      oldWidget.sizing.width != widget.sizing.width;

  @override
  void didUpdateWidget(covariant SingleItemDropper<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelectionControlled) {
      final textChanged = _editing.syncSelection(widget.selectedItem);
      keyboardNavigationManager.clearHighlights();
      if (textChanged) interaction.scrolling.resetFieldAfterFrame();
    }
    interaction.finishPendingBlur();
  }

  void _handleClear() {
    interaction.resetPopupToStart();
    _editing.clear();
    remoteSearch.request('', widget.search);
    safeSetState(keyboardNavigationManager.clearHighlights);
  }

  @override
  Widget buildPopup() => buildDropdownOverlay(
    isSelected: (item) => item.value == _selected?.value,
    onSelect: _selectDropdownItem,
    onDelete: deletionHandler(
      isActive: () => mounted && widget.enabled,
      removeFromSelection: _removeDeletedItem,
    ),
  );

  @override
  Widget buildInputField() => SingleSelectField<T>(
    configuration: widget.fieldConfiguration,
    fieldKey: fieldKey,
    inputKey: inputKey,
    textController: _controller,
    textScrollController: interaction.textScroll,
    focusNode: interaction.focusNode,
    decoration: fieldDecoration,
    typingEnabled: interaction.typingEnabled,
    isDropdownShowing: isPopupShowing,
    searchButton: buildSearchButton(),
    suffixIcons: buildSuffixIcons(_handleClear),
    onTap: interaction.focusAndOpen,
    onChanged: interaction.queryChanged,
    onSubmitted: _handleSubmit,
  );
}
