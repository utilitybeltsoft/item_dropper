import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_interaction_host.dart';
import '../common/item_dropper_item.dart';
import '../common/item_dropper_popup_session.dart';
import '../common/keyboard_navigation_manager.dart';
import 'single_select_editing_controller.dart';
import 'single_select_scroll_coordinator.dart';

/// Owns single-select focus, popup visibility, temporary typing and scrolling.
/// Live readers keep parent options and item changes current.
class SingleSelectInteractionController<T> extends ItemDropperPopupSession<T> {
  SingleSelectInteractionController({
    required this.editing,
    required super.host,
    required this.model,
    required this.keyboard,
  }) {
    scrolling = SingleSelectScrollCoordinator(
      popupController: scroll,
      fieldController: textScroll,
      isMounted: () => isAlive,
    );
    focusNode.addListener(_handleFocusChange);

    // Attach keyboard event handler for arrow key navigation
    focusNode.onKeyEvent = (node, event) {
      return keyboard.handleKeyEvent(
        event: event,
        filteredItems: model.filteredItems,
        scrollController: scroll,
        isMounted: () => isAlive,
        isDropdownOpen: overlay.isShowing,
        itemHeight: model.itemHeight,
        editingValue: editing.textController.value,
      );
    };

    // Minimal hook: when the field loses focus, reset horizontal scroll to start
    focusNode.addListener(_handleFocusSnapScroll);
  }

  final SingleSelectInteractionModel<T> model;
  final SingleSelectEditingController<T> editing;
  final KeyboardNavigationManager<T> keyboard;

  final textScroll = ScrollController();
  late final SingleSelectScrollCoordinator scrolling;

  @override
  TextEditingController get searchTextController => editing.textController;
  @override
  String get popupQuery =>
      editing.isUserEditing ? editing.textController.text : '';
  @override
  void beforeShow() => _waitThenScrollToSelected();
  @override
  void afterShow() => update(keyboard.clearHighlights);
  @override
  void afterDismiss() {
    finishPendingBlur();
    update(() {
      typing.reset(clearSearch: false);
      keyboard.clearHighlights();
    });
  }

  @override
  void handleUserQuery(String value) {
    _pendingBlur = null;
    editing.isUserEditing = true;
    if (focusNode.hasFocus) requestQuery(value, openPopup: true);
  }

  void _handleFocusSnapScroll() {
    if (!focusNode.hasFocus) scrolling.resetFieldAfterFrame();
  }

  String? _pendingBlur;

  bool get _needsRemoteResult =>
      canInteract && search.isLoading && editing.needsLabelLookup;

  // An outside press can dismiss the popup before the focus listener runs.
  // Keep only the request needed to validate the draft, in either order.
  @override
  void dismissOnBlur() => dismiss(cancelSearch: !_needsRemoteResult);

  void _handleFocusChange() {
    if (focusNode.hasFocus) {
      _pendingBlur = null;
      showIfClosed();
    } else if (_needsRemoteResult) {
      // Keep the draft protected from unchanged controlled parent rebuilds.
      _pendingBlur = editing.textController.text;
    } else {
      _validateDraft();
    }
    update(() {});
  }

  void _validateDraft() {
    // Explicit choices, including blank labels, are already committed.
    if (!editing.isUserEditing) return;
    editing.isUserEditing = false;
    editing.validateInput(editing.textController.text, model.sourceItems);
  }

  /// Called when the current request settles or is invalidated.
  void finishPendingBlur() {
    final draft = _pendingBlur;
    if (draft == null) return;
    if (!editing.isUserEditing || editing.textController.text != draft) {
      _pendingBlur = null;
      return;
    }
    if (search.isLoading) return;
    _pendingBlur = null;
    if (!canInteract || !search.hasResultsFor(draft)) {
      editing.cancelEditing();
      return;
    }
    _validateDraft();
  }

  void _waitThenScrollToSelected() {
    if (editing.selectedItem == null) return;

    final int selectedIndex = model.filteredItems.indexWhere(
      (it) =>
          it is ItemDropperItem<T> &&
          it is! ItemDropperGroupHeader &&
          it is! ItemDropperAddAction &&
          it.value == editing.selectedItem?.value,
    );
    if (selectedIndex < 0) return;

    scrolling.centerAfterLayout(selectedIndex, () => model.itemHeight);
  }

  @override
  void prepareFieldTap() {
    // Keep the current caret or selection when tapping an active editor.
    if (!focusNode.hasFocus) {
      editing.textController.selection = TextSelection.collapsed(
        offset: editing.textController.text.length,
      );
    }
  }

  @override
  void disposeInteractionResources() {
    scrolling.dispose();
    keyboard.clearHighlights();
    focusNode.removeListener(_handleFocusChange);
    focusNode.removeListener(_handleFocusSnapScroll);
    textScroll.dispose();
  }
}
