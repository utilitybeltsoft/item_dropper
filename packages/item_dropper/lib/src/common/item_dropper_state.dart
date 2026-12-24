import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/item_dropper_deletion_handler.dart';
import '../utils/item_dropper_layout_utils.dart';
import 'after_frame.dart';
import 'dropdown_popup.dart';
import 'item_dropper_base.dart';
import 'item_dropper_controller.dart';
import 'item_dropper_controller_binding.dart';
import 'item_dropper_decoration_builder.dart';
import 'item_dropper_field_layout.dart';
import 'item_dropper_filter_controller.dart';
import 'item_dropper_item.dart';
import 'item_dropper_interaction_host.dart';
import 'item_dropper_popup_configuration.dart';
import 'item_dropper_search.dart';
import 'item_dropper_localizations.dart';
import 'item_dropper_popup_route_guard.dart';
import 'item_dropper_popup_session.dart';
import 'item_dropper_search_controller.dart';
import 'item_dropper_search_lifecycle.dart';
import 'item_dropper_suffix_icons.dart';
import 'item_dropper_typing_mode.dart';
import 'item_dropper_with_overlay.dart';
import 'live_region_manager.dart';
import 'keyboard_navigation_manager.dart';
import 'search_keyboard_button.dart';

/// Shared widget lifecycle and composition for both selection modes.
/// Selection controllers supply the focus, filtering and command behavior.
abstract class ItemDropperState<T, W extends ItemDropperBase<T>>
    extends State<W>
    implements ItemDropperInteractionHost<T> {
  final _popupRoute = ItemDropperPopupRouteGuard();
  final _filterController = ItemDropperFilterController<T>();
  late final KeyboardNavigationManager<T> keyboardNavigationManager;
  final _decoration = ItemDropperDecorationBuilder();
  final _internalInputKey = GlobalKey();
  GlobalKey get inputKey => widget.inputKey ?? _internalInputKey;
  GlobalKey get fieldKey => inputKey;
  ItemDropperPopupSession<T> get interaction;
  bool get canInteract => mounted && widget.enabled && _popupRoute.isActive;
  @override
  bool get canOpenPopup => canInteract && _popupRoute.canOpen;

  @override
  bool get isMounted => mounted;
  @override
  bool get isEnabled => canInteract;
  @override
  ItemDropperTypingMode get typingMode => widget.resolvedTypingMode;
  @override
  ItemDropperSearch<T>? get searchPolicy => widget.search;
  @override
  void rebuild(VoidCallback update) => safeSetState(update);
  @override
  void requestRebuild() => safeSetState(() {});

  ItemDropperRowStyle get _rowStyle => ItemDropperRowStyle(
    baseContentHeight: widget.sizing.baseContentHeight,
    itemHeight: widget.sizing.itemHeight,
    fieldTextStyle: widget.style.fieldTextStyle,
    popupTextStyle: widget.style.popupTextStyle,
    popupGroupHeaderStyle: widget.style.popupGroupHeaderStyle,
    borderInsets: widget.style.fieldDecoration?.padding,
    hasCustomBuilder: widget.popupItemBuilder != null,
    hasCustomGroupHeaderBuilder: widget.popupGroupHeaderBuilder != null,
    highlightMatches: widget.search?.highlightMatches ?? true,
    foldDiacritics: widget.search?.foldDiacritics ?? true,
    matchHighlightStyle: widget.search?.matchHighlightStyle,
  );

  ItemDropperPopupConfiguration<T> get _popupConfiguration =>
      ItemDropperPopupConfiguration<T>(
        rows: _rowStyle,
        popupWidth: widget.sizing.popupWidth,
        maxDropdownHeight: widget.sizing.maxDropdownHeight,
        elevation: widget.style.elevation,
        showScrollbar: widget.style.showScrollbar,
        scrollbarThickness: widget.style.scrollbarThickness,
        itemBuilder: widget.popupItemBuilder,
        addItemBuilder: widget.popupAddItemBuilder,
        groupHeaderBuilder: widget.popupGroupHeaderBuilder,
        localizations: localizations,
        search: widget.search,
      );

  ItemDropperController? get externalController => widget.controller;
  Iterable<ItemDropperItem<T>> get parentSelection;
  Iterable<ItemDropperItem<T>> get currentSelection;
  List<ItemDropperItem<T>>? _debugParentSelection;
  bool _debugWarnedAboutIgnoredSelection = false;

  bool _debugCheckParentSelection() {
    final incoming = parentSelection.toList(growable: false);
    final previous = _debugParentSelection;
    _debugParentSelection = incoming;
    if (!widget.isSelectionControlled &&
        previous != null &&
        !listEquals(previous, incoming) &&
        !listEquals(incoming, currentSelection.toList(growable: false)) &&
        !_debugWarnedAboutIgnoredSelection) {
      _debugWarnedAboutIgnoredSelection = true;
      debugPrint(
        'item_dropper: Parent selection update ignored because '
        'isSelectionControlled is false. Set isSelectionControlled: true '
        'for parent-driven updates, or keep the supplied selection initial-only. '
        'This warning appears once per dropdown in debug builds.',
      );
    }
    return true;
  }

  bool get searchHasFocus => interaction.focusNode.hasFocus;
  bool get isPopupShowing => interaction.overlay.isShowing;
  @override
  void clearHighlights() => keyboardNavigationManager.clearHighlights();
  @override
  void searchChanged(String value) => widget.onSearchChanged?.call(value);
  void handleSearchUpdate() => safeSetState(() {});
  void showSearchPopup() => interaction.show();
  void initializeSelectionState();
  void handleEscape() => dismissPopup();
  void openFromKeyboard() => showSearchPopup();
  void openFromController() => interaction.focusAndOpen();
  void dismissPopup() => interaction.dismiss();
  void focusFromController() => interaction.requestFocus();
  void clearFromController();
  void disposeSelectionResources();

  @override
  void initState() {
    super.initState();
    _initializeCommonState();
    initializeSelectionState();
    assert(_debugCheckParentSelection());
    _filterController.configureSearch(widget.search);
  }

  /// Both modes create shared managers before selection/interaction resources,
  /// then configure their local search against the initial widget options.
  void _initializeCommonState() {
    keyboardNavigationManager =
        widget.testHooks?.createKeyboardNavigationManager(
          onRequestRebuild: () => safeSetState(() {}),
          onEscape: handleEscape,
          onOpenDropdown: openFromKeyboard,
        ) ??
        KeyboardNavigationManager<T>(
          onRequestRebuild: () => safeSetState(() {}),
          onEscape: handleEscape,
          onOpenDropdown: openFromKeyboard,
        );
  }

  @protected
  BoxDecoration get fieldDecoration => _decoration.get(
    isFocused: searchHasFocus,
    customDecoration: widget.style.fieldDecoration,
  );

  ItemDropperLocalizations get localizations =>
      widget.localizations ?? ItemDropperLocalizations.english;

  late final searchLifecycle = ItemDropperSearchLifecycle<T>(
    canInteract: () => canInteract,
    isFocused: () => searchHasFocus,
    isShowing: () => isPopupShowing,
    clearHighlights: clearHighlights,
    show: showSearchPopup,
    rebuild: handleSearchUpdate,
  );
  ItemDropperSearchController<T> get remoteSearch => searchLifecycle.controller;
  @override
  ItemDropperSearchController<T> get searchController => remoteSearch;
  List<ItemDropperRow<T>> get searchItems =>
      remoteSearch.sourceItems(widget.items);
  List<ItemDropperRow<T>> get filteredItems;
  String get popupQuery => interaction.popupQuery;

  /// Keyboard scrolling and selection centering follow the current popup rows.
  double get itemHeight => ItemDropperLayoutUtils.configuredItemHeight(
    context: context,
    style: _rowStyle,
    items: filteredItems,
    searchText: popupQuery,
  );

  @protected
  List<ItemDropperRow<T>> filterItems({
    required String searchText,
    required bool isUserEditing,
    Set<T>? excludeValues,
    int? selectionVersion,
  }) {
    if (remoteSearch.isLoading || remoteSearch.error != null) {
      _filterController.clearCache();
      return [];
    }
    return _filterController.filteredItems(
      items: searchItems,
      searchText: searchText,
      isUserEditing: isUserEditing,
      excludeValues: excludeValues,
      selectionVersion: selectionVersion,
      hasOnAddItemCallback: widget.onAddItem != null,
      localizations: localizations,
    );
  }

  late final _controllerBinding = ItemDropperControllerBinding(
    isMounted: () => mounted,
    open: openFromController,
    close: dismissPopup,
    focus: focusFromController,
    clear: clearFromController,
  );
  ItemDropperController? _boundController;
  bool _hasBoundController = false;
  late final liveRegionManager = LiveRegionManager(
    onUpdate: () => safeSetState(() {}),
  );

  /// Called after the selection mode's command targets have been initialized.
  @protected
  void bindController() {
    _boundController = externalController;
    _hasBoundController = true;
    _controllerBinding.update(externalController);
  }

  void _ensureControllerBound() {
    if (!_hasBoundController ||
        !identical(_boundController, externalController)) {
      bindController();
    }
  }

  void safeSetState(VoidCallback update) {
    if (mounted) setState(update);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _popupRoute.update(context);
    // Subscribe to viewport and direction changes before measuring the field.
    MediaQuery.maybeOf(context);
    Directionality.maybeOf(context);
    invalidateFieldLayout();
  }

  @protected
  bool fieldLayoutChanged(W oldWidget) =>
      oldWidget.sizing.baseContentHeight != widget.sizing.baseContentHeight ||
      oldWidget.style.fieldTextStyle != widget.style.fieldTextStyle ||
      oldWidget.style.fieldDecoration != widget.style.fieldDecoration;

  /// Popup placement needs the new field bounds, available after layout.
  @protected
  void invalidateFieldLayout() =>
      afterFrame(() => mounted, onFieldLayoutChanged);

  @protected
  void onFieldLayoutChanged() {
    if (isPopupShowing) safeSetState(() {});
  }

  @override
  void didUpdateWidget(covariant W oldWidget) {
    super.didUpdateWidget(oldWidget);
    assert(_debugCheckParentSelection());
    if (!identical(_boundController, externalController)) bindController();
    if (!identical(oldWidget.search, widget.search)) {
      _filterController.configureSearch(widget.search);
    }
    searchLifecycle.updatePolicy(widget.search);
    _filterController.validateItems(searchItems);
    if (oldWidget.resolvedTypingMode != widget.resolvedTypingMode) {
      interaction.typingOptionsChanged();
    }
    if (fieldLayoutChanged(oldWidget)) invalidateFieldLayout();
    if (oldWidget.enabled && !widget.enabled) interaction.disableAfterFrame();
  }

  @override
  void deactivate() {
    _controllerBinding.deactivate();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    bindController();
  }

  @override
  void dispose() {
    _popupRoute.dispose();
    _controllerBinding.dispose();
    searchLifecycle.dispose();
    liveRegionManager.dispose();
    keyboardNavigationManager.dispose();
    disposeSelectionResources();
    super.dispose();
  }

  @protected
  Widget? buildSearchButton() {
    if (typingMode != ItemDropperTypingMode.searchButton) return null;
    return SearchKeyboardButton(
      size: widget.fieldConfiguration.metrics(context).controlSize,
      enabled: widget.enabled,
      active: interaction.searchActivated,
      localizations: localizations,
      onActivate: interaction.activateSearch,
      onDismiss: interaction.dismiss,
    );
  }

  @protected
  ItemDropperSuffixIcons? buildSuffixIcons(VoidCallback onClear) {
    final configuration = widget.fieldConfiguration;
    if (!configuration.showClearButton &&
        !configuration.showDropdownPositionIcon) {
      return null;
    }
    return ItemDropperSuffixIcons(
      configuration: configuration,
      controlSize: configuration.metrics(context).controlSize,
      isDropdownShowing: isPopupShowing,
      onClearPressed: onClear,
      onArrowPressed: interaction.togglePopup,
    );
  }

  /// Omit delete gestures without a callback. Recheck both the callback and
  /// the source item after confirmation in case the parent changed either.
  @protected
  Future<void> Function(BuildContext, ItemDropperItem<T>)? deletionHandler({
    required bool Function() isActive,
    required ValueChanged<ItemDropperItem<T>> removeFromSelection,
  }) {
    if (widget.onDeleteItem == null) return null;
    return (context, item) => ItemDropperDeletionHandler.confirmAndDelete(
      context: context,
      item: item,
      localizations: localizations,
      canDelete: () => isActive() && widget.onDeleteItem != null,
      isItemCurrent: () => searchItems.contains(item),
      removeFromSelection: () => removeFromSelection(item),
      onDeleteItem: (item) => widget.onDeleteItem!(item),
      refreshItems: () {
        remoteSearch.removeItem(item.value);
        // The same index can now point to a different choice.
        clearHighlights();
        requestRebuild();
      },
    );
  }

  /// Anchors both the result list and status messages to the same field.
  @protected
  Widget buildDropdownOverlay({
    BuildContext? fallbackContext,
    required bool Function(ItemDropperItem<T>) isSelected,
    required ValueChanged<ItemDropperRow<T>> onSelect,
    void Function(BuildContext, ItemDropperItem<T>)? onDelete,
    bool isAtLimit = false,
  }) {
    if (!canInteract) return const SizedBox.shrink();

    final items = filteredItems;
    final inputContext = fieldKey.currentContext ?? fallbackContext;
    if (inputContext == null) return const SizedBox.shrink();

    final popup = DropdownPopup<T>(
      configuration: _popupConfiguration,
      layerLink: interaction.layerLink,
      scrollController: interaction.scroll,
      keyboard: keyboardNavigationManager,
      searchText: popupQuery,
      isSelected: (row) => row is ItemDropperItem<T> && isSelected(row),
      onSelect: onSelect,
      onDelete: onDelete,
    );
    final message = searchLifecycle.popupMessage(
      localizations: localizations,
      isEmpty: items.isEmpty,
      isAtLimit: isAtLimit,
    );
    if (message == null) return popup.buildList(inputContext, items);
    return popup.buildInfo(
      inputContext,
      message,
      onRetry: remoteSearch.error == null ? null : searchLifecycle.retry,
    );
  }

  Widget buildPopup();
  Widget buildInputField();

  @override
  Widget build(BuildContext context) {
    _decoration.configureTheme(Theme.of(context), enabled: widget.enabled);
    _ensureControllerBound();
    return ItemDropperFieldLayout(
      width: widget.sizing.width,
      onSizeChanged: onFieldLayoutChanged,
      child: Stack(
        children: [
          ItemDropperWithOverlay(
            overlayIsPositioned: true,
            layerLink: interaction.layerLink,
            overlayController: interaction.overlay,
            fieldKey: fieldKey,
            onDismiss: interaction.dismissOnBlur,
            overlay: buildPopup(),
            inputField: buildInputField(),
          ),
          liveRegionManager.build(),
        ],
      ),
    );
  }
}
