import 'package:item_dropper/src/common/after_frame.dart';
import 'package:flutter/widgets.dart';

import 'item_dropper_typing_mode.dart';
import 'rebuild_scheduler.dart';

/// Owns temporary typing and invalidates deferred activation after a session ends.
/// Selection modes provide their focus/selection and search-reset behavior.
class ItemDropperTypingSession {
  ItemDropperTypingSession({
    required this.isAlive,
    required this.isEnabled,
    required this.canOpenPopup,
    required this.typingMode,
    required this.rebuild,
    required this.onActivate,
    required this.onDismiss,
    this.onResetSearch,
    this.onDisable,
  });

  final bool Function() isAlive;
  final bool Function() isEnabled;
  final bool Function() canOpenPopup;
  final ItemDropperTypingMode Function() typingMode;
  final RebuildInvoker rebuild;
  final VoidCallback onActivate;
  final VoidCallback onDismiss;
  final VoidCallback? onResetSearch;
  final VoidCallback? onDisable;

  bool _searchActivated = false;
  bool _disposed = false;
  int _activation = 0;

  bool get _alive => !_disposed && isAlive();
  bool get searchActivated => _searchActivated;
  bool get typingEnabled =>
      typingMode() == ItemDropperTypingMode.typing ||
      (typingMode() == ItemDropperTypingMode.searchButton && _searchActivated);

  void activateSearch() {
    if (!_alive ||
        !canOpenPopup() ||
        typingMode() != ItemDropperTypingMode.searchButton) {
      return;
    }
    final activation = ++_activation;
    // EditableText opens its input connection when readOnly becomes false.
    // Keep existing focus to avoid running blur validation during activation.
    rebuild(() => _searchActivated = true);
    afterFrame(
      () =>
          _alive &&
          canOpenPopup() &&
          typingEnabled &&
          activation == _activation,
      onActivate,
    );
  }

  void cancelPendingActivation() => _activation++;

  void reset({bool clearSearch = true}) {
    cancelPendingActivation();
    if (!_searchActivated) return;
    _searchActivated = false;
    if (clearSearch) onResetSearch?.call();
  }

  void typingOptionsChanged() {
    reset(clearSearch: typingMode() != ItemDropperTypingMode.typing);
    if (typingMode() == ItemDropperTypingMode.typing) return;
    afterFrame(
      () => _alive && typingMode() != ItemDropperTypingMode.typing,
      onDismiss,
    );
  }

  void disableAfterFrame() {
    onDisable?.call();
    reset();
    afterFrame(() => _alive && !isEnabled(), onDismiss);
  }

  void dispose() {
    _disposed = true;
    cancelPendingActivation();
  }
}
