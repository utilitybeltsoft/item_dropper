import 'package:flutter/foundation.dart';

/// Optional imperative commands for one single- or multi-select dropdown.
///
/// Selection remains owned by the dropdown/parent and is reported by `onChanged`.
/// Commands before attachment, after detachment or after disposal do nothing.
/// Dispose this controller when its owning application State is disposed; it
/// ignores attachment after disposal. One controller cannot control two mounted
/// dropdowns.
class ItemDropperController {
  Object? _owner;
  VoidCallback? _open;
  VoidCallback? _close;
  VoidCallback? _focus;
  VoidCallback? _clear;
  bool _disposed = false;

  bool get isAttached => _owner != null;

  /// Focus and open the dropdown. Disabled, covered or entering fields ignore it.
  void open() {
    _open?.call();
  }

  /// Close the popup and release focus, including temporary typing activation.
  void close() {
    _close?.call();
  }

  /// Request normal field focus, which may also open its popup.
  /// Disabled, covered or entering fields ignore this command.
  void focus() {
    _focus?.call();
  }

  /// Clear the selection and search text in one operation.
  /// Changed selections notify `onChanged`; disabled dropdowns ignore this.
  void clear() {
    _clear?.call();
  }

  /// Attach command handlers, or ignore them if this controller is disposed.
  @internal
  void attach(
    Object owner, {
    required VoidCallback open,
    required VoidCallback close,
    required VoidCallback focus,
    required VoidCallback clear,
  }) {
    if (_disposed) return;
    if (_owner != null && !identical(_owner, owner)) {
      throw StateError(
        'An ItemDropperController can control only one mounted dropdown.',
      );
    }
    _owner = owner;
    _open = open;
    _close = close;
    _focus = focus;
    _clear = clear;
  }

  @internal
  void detach(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _open = _close = _focus = _clear = null;
  }

  /// Release the attached dropdown and ignore later commands, including calls
  /// from asynchronous callbacks. Repeated disposal and later attachment are safe;
  /// later attachment does not restore this controller's command handlers.
  void dispose() {
    if (_owner != null) detach(_owner!);
    _disposed = true;
  }
}
