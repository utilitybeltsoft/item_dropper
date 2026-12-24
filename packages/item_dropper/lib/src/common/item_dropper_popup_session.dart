import 'package:material_ui/material_ui.dart';

import 'item_dropper_interaction_host.dart';
import 'item_dropper_search_controller.dart';
import 'item_dropper_typing_session.dart';

/// Shared interaction lifecycle; selection modes supply text and focus policy.
abstract class ItemDropperPopupSession<T> {
  ItemDropperPopupSession({required this.host});

  final ItemDropperInteractionHost<T> host;
  ItemDropperSearchController<T> get search => host.searchController;
  final focusNode = FocusNode();
  // A list replaced by a loading message must reopen at the start.
  final scroll = ScrollController(keepScrollOffset: false);
  final layerLink = LayerLink();
  final overlay = OverlayPortalController();
  bool _disposed = false;

  bool get isAlive => !_disposed && host.isMounted;
  bool get canInteract => isAlive && host.isEnabled;
  bool get canOpen => canInteract && host.canOpenPopup;
  TextEditingController get searchTextController;
  String get popupQuery => searchTextController.text;

  void beforeShow();
  void afterShow() => update(() {});
  void prepareFieldTap() {}
  void focusEditor() => focusNode.requestFocus();
  void focusForToggle() => focusEditor();
  void beforeDismiss() {}
  void releaseFocus() => focusNode.unfocus();
  void afterDismiss() {}
  void afterToggleClosed() {}
  void resetSearch() {}
  void disposeInteractionResources();

  late final typing = ItemDropperTypingSession(
    isAlive: () => isAlive,
    isEnabled: () => host.isEnabled,
    canOpenPopup: () => canOpen,
    typingMode: () => host.typingMode,
    rebuild: update,
    onActivate: _activateSearch,
    onDismiss: dismiss,
    onResetSearch: resetSearch,
    onDisable: () => search.cancel(),
  );

  bool get searchActivated => typing.searchActivated;
  bool get typingEnabled => typing.typingEnabled;

  void update(VoidCallback action) {
    if (isAlive) host.rebuild(action);
  }

  void _activateSearch() {
    focusEditor();
    searchTextController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: searchTextController.text.length,
    );
    showIfClosed();
  }

  /// Field taps and controller opens must also work when focus hasn't changed.
  void focusAndOpen() {
    if (!canOpen) return;
    prepareFieldTap();
    focusEditor();
    showIfClosed();
  }

  /// Focus can arrive before or after a tap. Only the first event needs results.
  void showIfClosed() {
    if (!overlay.isShowing) show();
  }

  /// Requests results before applying route guards, then opens once.
  void show() {
    if (!canInteract) return;
    search.request(popupQuery, host.searchPolicy);
    _openPopup();
  }

  bool _openPopup() {
    if (!canOpen || overlay.isShowing) return false;
    beforeShow();
    overlay.show();
    afterShow();
    return true;
  }

  /// Only TextField.onChanged reports user edits. Notify the parent last so
  /// it can synchronously clear or close the dropdown without reopening it.
  void queryChanged(String value) {
    if (!canInteract) return;
    handleUserQuery(value);
    host.searchChanged(value);
  }

  void handleUserQuery(String value);

  /// Opening a closed popup already clears highlights and rebuilds the field.
  void requestQuery(String value, {required bool openPopup}) {
    resetPopupToStart();
    search.request(value, host.searchPolicy);
    if (openPopup && _openPopup()) return;
    update(host.clearHighlights);
  }

  void hide() {
    if (overlay.isShowing) overlay.hide();
  }

  /// Reset immediately so later keyboard navigation keeps its scroll position.
  void resetPopupToStart() {
    if (!isAlive || !scroll.hasClients) return;
    final position = scroll.position;
    if (position.hasContentDimensions &&
        position.pixels != position.minScrollExtent) {
      scroll.jumpTo(position.minScrollExtent);
    }
  }

  void requestFocus() {
    if (canOpen) focusNode.requestFocus();
  }

  /// Single-select can still need remote results to validate a draft on blur.
  void dismissOnBlur() => dismiss();

  void dismiss({bool cancelSearch = true}) {
    if (!isAlive) return;
    if (cancelSearch) search.cancel();
    typing.cancelPendingActivation();
    beforeDismiss();
    releaseFocus();
    afterDismiss();
    hide();
  }

  void togglePopup() {
    if (!canOpen) return;
    if (overlay.isShowing) {
      dismiss();
      afterToggleClosed();
    } else {
      focusForToggle();
      show();
    }
  }

  void activateSearch() => typing.activateSearch();
  void resetTemporarySearch() => typing.reset();
  void typingOptionsChanged() => typing.typingOptionsChanged();
  void disableAfterFrame() => typing.disableAfterFrame();

  /// Releases session resources. [OverlayPortal] removes its child on unmount.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    typing.dispose();
    disposeInteractionResources();
    scroll.dispose();
    focusNode.dispose();
  }
}
