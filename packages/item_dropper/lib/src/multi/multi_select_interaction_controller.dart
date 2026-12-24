import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_interaction_host.dart';
import '../common/item_dropper_popup_session.dart';
import 'multi_select_chip_focus_node_controller.dart';
import 'multi_select_focus_manager.dart';

/// Owns the multi-select popup/focus session and its editable field resources.
/// Inputs are live readers so parent option/callback changes are not captured.
class MultiSelectInteractionController<T> extends ItemDropperPopupSession<T> {
  MultiSelectInteractionController({
    required super.host,
    required this.model,
    required this.chipNodes,
  }) {
    focus = MultiSelectFocusManager<T>(
      focusNode: focusNode,
      onFocusVisualStateChanged: () => update(() {}),
      onFocusChanged: _focusChanged,
      onRemoveChip: model.removeChip,
    );
  }

  final MultiSelectInteractionModel<T> model;
  final MultiSelectChipFocusNodeController chipNodes;

  final text = TextEditingController();
  late final MultiSelectFocusManager<T> focus;
  @override
  TextEditingController get searchTextController => text;
  @override
  void beforeShow() => host.clearHighlights();
  @override
  void focusEditor() => focus.gainTextFieldFocus();
  @override
  void focusForToggle() => focus.gainFocus();
  @override
  void resetSearch() => text.clear();

  void _focusChanged() {
    if (!isAlive) return;
    host.requestRebuild();
    if (focus.isFocused) showIfClosed();
  }

  @override
  void requestFocus() {
    if (canOpen) focus.focusTextField();
  }

  @override
  void beforeDismiss() {
    if (searchActivated) update(resetTemporarySearch);
  }

  @override
  void releaseFocus() {
    final focusedTarget = focus.focusTarget;
    focus.loseFocus();
    if (focusedTarget is ChipMultiSelectFocusTarget &&
        chipNodes.containsIndex(focusedTarget.index)) {
      chipNodes
          .nodeForIndex(focusedTarget.index, enabled: host.isEnabled)
          .unfocus();
    }
  }

  @override
  void afterToggleClosed() => update(host.clearHighlights);

  /// Closing at the selection limit retains the existing focus policy.
  void reachedLimit() {
    if (searchActivated) {
      typing.reset(clearSearch: false);
      focus.loseFocus();
    }
    hide();
  }

  void clearSearch() {
    resetPopupToStart();
    text.clear();
    if (!model.isAtLimit && (focus.isFocused || overlay.isShowing)) {
      search.request('', host.searchPolicy);
    } else {
      search.reset();
    }
  }

  @override
  void handleUserQuery(String value) {
    requestQuery(value, openPopup: focus.isFocused);
    if (!focus.isFocused && model.filteredIsEmpty && !model.isAtLimit) {
      hide();
    }
  }

  @override
  void disposeInteractionResources() {
    focus.dispose();
    text.dispose();
  }
}
