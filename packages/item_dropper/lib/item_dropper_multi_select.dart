import 'package:item_dropper/src/common/item_dropper_interaction_host.dart';
import 'package:item_dropper/src/common/item_dropper_state.dart';
import 'package:item_dropper/src/multi/multi_select_interaction_controller.dart';
import 'package:item_dropper/src/multi/multi_select_selection_coordinator.dart';
import 'package:item_dropper/src/common/item_dropper_localizations.dart';
import 'package:item_dropper/src/multi/multi_select_key_router.dart';
import 'package:item_dropper/src/multi/multi_select_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/src/common/item_dropper_common.dart';
import 'package:item_dropper/src/multi/multi_select_chip_focus_node_controller.dart';
import 'package:item_dropper/src/multi/multi_select_chip_layout_controller.dart';
import 'package:item_dropper/src/multi/multi_select_focus_manager.dart';
import 'package:item_dropper/src/multi/multi_select_highlight_policy.dart';
import 'package:item_dropper/src/multi/multi_select_selection_manager.dart';

/// Multi-select dropdown widget
/// Allows selecting multiple items with chip-based display
class MultiItemDropper<T> extends ItemDropperBase<T> {
  /// The parent-provided selection. Null is treated as empty when controlled.
  final List<ItemDropperItem<T>>? selectedItems;

  /// Called when the selection changes (required).
  /// Runs after the selection update is applied, including queued changes.
  final void Function(List<ItemDropperItem<T>>) onChanged;

  /// Maximum number of items selectable (null means unlimited).
  /// Changes take effect on rebuild. Lowering the limit preserves existing
  /// selections and blocks additions until the count is below the new limit.
  final int? maxSelected;

  /// Decoration for selected chips. Null uses the theme's default chip style.
  /// Custom decoration is preserved when chips gain focus or the theme changes.
  final BoxDecoration? selectedChipDecoration;

  const MultiItemDropper({
    super.key,
    required super.items,
    super.search,
    this.selectedItems,
    super.isSelectionControlled,
    required this.onChanged,
    super.popupItemBuilder,
    super.popupAddItemBuilder,
    super.popupGroupHeaderBuilder,

    super.enabled,
    super.sizing,
    super.style,
    super.typingMode,

    super.hintText,
    this.maxSelected,
    this.selectedChipDecoration,
    super.onAddItem,
    super.onDeleteItem,
    super.inputKey,

    super.showDropdownPositionIcon,
    super.showClearButton,
    super.localizations,
    super.controller,
    super.onSearchChanged,
    super.testHooks,
  }) : assert(
         maxSelected == null || maxSelected >= 1,
         'maxSelected must be null or >= 1',
       );

  @override
  State<MultiItemDropper<T>> createState() => _MultiItemDropperState<T>();
}

class _MultiItemDropperState<T> extends ItemDropperState<T, MultiItemDropper<T>>
    implements
        MultiSelectInteractionModel<T>,
        MultiSelectSelectionCoordinatorHost<T> {
  @override
  bool get isAtLimit => _selectionManager.isMaxReached();
  @override
  bool get filteredIsEmpty => filteredItems.isEmpty;
  @override
  void removeChip(ItemDropperItem<T> item) => _selection.removeChip(item);
  @override
  void requestRebuild() => _requestRebuild();

  @override
  Iterable<ItemDropperItem<T>> get parentSelection =>
      widget.selectedItems ?? const [];
  @override
  Iterable<ItemDropperItem<T>> get currentSelection =>
      _selectionManager.selected;

  @override
  bool get searchHasFocus => _focusManager.isFocused;

  @override
  late final MultiSelectInteractionController<T> interaction;
  late final MultiSelectSelectionCoordinator<T> _selection;
  TextEditingController get _searchController => interaction.text;
  MultiSelectSelectionManager<T> get _selectionManager => _selection.manager;

  final RebuildScheduler _rebuildScheduler = RebuildScheduler();

  // Unified focus manager handles both TextField and chip focus
  MultiSelectFocusManager<T> get _focusManager => interaction.focus;

  late final MultiSelectChipLayoutController _chipLayoutController;
  late final MultiSelectChipFocusNodeController _chipFocusNodeController;
  late final MultiSelectHighlightPolicy _highlightPolicy;

  bool get _hasSearchFeedback => remoteSearch.hasRemoteSource;

  @override
  List<ItemDropperRow<T>> get coordinatorFilteredItems => filteredItems;
  @override
  bool get coordinatorHasRemoteSource => _hasSearchFeedback;
  @override
  ItemDropperLocalizations get coordinatorLocalizations => localizations;
  @override
  ItemDropperItem<T>? Function(String)? get coordinatorAddItem =>
      widget.onAddItem;
  @override
  void coordinatorRebuild(VoidCallback update) => _requestRebuild(update);
  @override
  void coordinatorNotifySelection(List<ItemDropperItem<T>> items) =>
      widget.onChanged(items);
  @override
  void coordinatorAnnounce(String message) =>
      liveRegionManager.announce(message);
  @override
  void coordinatorMeasureField() => _measureContainerHeight();

  double? _lastFieldWidth;

  @override
  void onFieldLayoutChanged() {
    if (!mounted) return;
    final box = fieldKey.currentContext?.findRenderObject();
    var widthChanged = false;
    if (box is RenderBox && box.hasSize) {
      widthChanged =
          _lastFieldWidth != null && _lastFieldWidth != box.size.width;
      _lastFieldWidth = box.size.width;
    }
    if (widthChanged) _chipLayoutController.invalidateChipMeasurements();
    if (widthChanged || isPopupShowing) safeSetState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _focusManager.textDirection = Directionality.of(context);
  }

  @override
  void invalidateFieldLayout() {
    _chipLayoutController.invalidateChipMeasurements();
    super.invalidateFieldLayout();
  }

  @override
  void initializeSelectionState() {
    _chipLayoutController = MultiSelectChipLayoutController();
    _chipFocusNodeController = MultiSelectChipFocusNodeController();
    _highlightPolicy = MultiSelectHighlightPolicy();
    interaction = MultiSelectInteractionController<T>(
      host: this,
      model: this,
      chipNodes: _chipFocusNodeController,
    );
    // Initialize selection manager with callbacks
    final manager = MultiSelectSelectionManager<T>(
      maxSelected: widget.maxSelected,
      // Manager changes refresh local visuals; the coordinator notifies parents.
      onSelectionChanged: _requestRebuild,
    );

    _selection = MultiSelectSelectionCoordinator<T>(
      manager: manager,
      interaction: interaction,
      keyboard: keyboardNavigationManager,
      chipNodes: _chipFocusNodeController,
      highlights: _highlightPolicy,
      host: this,
    );
    _selection.initialize(widget.selectedItems ?? []);

    interaction.focusNode.onKeyEvent = MultiSelectKeyRouter<T>(
      focus: _focusManager,
      selection: _selectionManager,
      text: _searchController,
      keyboard: keyboardNavigationManager,
      scrollController: interaction.scroll,
      items: () => filteredItems,
      rowHeight: () => itemHeight,
      isMounted: () => mounted,
      isDropdownOpen: () => isPopupShowing,
    ).handle;
  }

  @override
  void openFromKeyboard() {
    _focusManager.gainFocus();
    interaction.show();
  }

  @override
  void clearFromController() => _selection.clearFromController();

  @override
  List<ItemDropperRow<T>> get filteredItems => filterItems(
    searchText: _searchController.text,
    isUserEditing: true,
    excludeValues: _selectionManager.selectedValues,
    selectionVersion: _selectionManager.selectionVersion,
  );

  @override
  bool fieldLayoutChanged(MultiItemDropper<T> oldWidget) =>
      super.fieldLayoutChanged(oldWidget) ||
      oldWidget.resolvedTypingMode != widget.resolvedTypingMode ||
      oldWidget.selectedChipDecoration != widget.selectedChipDecoration;

  @override
  void didUpdateWidget(covariant MultiItemDropper<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selection.syncParent(
      items: widget.selectedItems,
      shouldSync: widget.isSelectionControlled,
      maximum: widget.maxSelected,
      maximumChanged: oldWidget.maxSelected != widget.maxSelected,
    );
  }

  @override
  void disposeSelectionResources() {
    _chipFocusNodeController.dispose();
    interaction.dispose();
  }

  @override
  Widget buildPopup() => buildDropdownOverlay(
    fallbackContext: context,
    isSelected: _selectionManager.isSelected,
    onSelect: _selection.toggle,
    onDelete: deletionHandler(
      isActive: () => interaction.canInteract,
      removeFromSelection: _selection.removeDeletedItem,
    ),
    isAtLimit: isAtLimit,
  );

  @override
  Widget buildInputField() => MultiSelectField<T>(
    configuration: widget.fieldConfiguration,
    chipDecoration: widget.selectedChipDecoration,
    typingEnabled: interaction.typingEnabled,
    onLayoutChanged: onFieldLayoutChanged,
    searchButton: buildSearchButton(),
    suffixIcons: buildSuffixIcons(_selection.clearPressed),
    selectedItems: _selectionManager.selected,
    fieldKey: fieldKey,
    decoration: fieldDecoration,
    inputFocusNode: interaction.focusNode,
    textController: _searchController,
    focusManager: _focusManager,
    layoutController: _chipLayoutController,
    chipFocusNodes: _chipFocusNodeController,
    isDropdownShowing: isPopupShowing,
    onTap: interaction.focusAndOpen,
    onRemoveChip: _selection.removeChip,
    onSearchChanged: interaction.queryChanged,
    onSubmit: _selection.submit,
  );

  // Central rebuild mechanism - coalesces nested rebuild requests.
  void _requestRebuild([void Function()? stateUpdate]) {
    _rebuildScheduler.request(
      mounted: mounted,
      rebuild: safeSetState,
      update: stateUpdate,
    );
  }

  /// Measure Container height and trigger rebuild if it changed
  /// This ensures overlay repositions immediately when chips wrap to a new row
  void _measureContainerHeight() {
    _chipLayoutController.scheduleContainerHeightMeasurement(
      fieldContext: fieldKey.currentContext,
      isMounted: () => mounted,
      isOverlayShowing: () => isPopupShowing,
      onHeightChanged: () {
        // Trigger rebuild so overlay recalculates position with new height
        safeSetState(() {});
      },
    );
  }
}
