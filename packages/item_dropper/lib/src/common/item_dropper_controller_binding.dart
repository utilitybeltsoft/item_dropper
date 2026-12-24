import 'package:item_dropper/src/common/after_frame.dart';
import 'package:flutter/widgets.dart';

import 'item_dropper_controller.dart';

/// Owns command attachment and invalidates deferred handoffs across lifecycle
/// changes. It never owns or disposes the application's public controller.
class ItemDropperControllerBinding {
  ItemDropperControllerBinding({
    required this.isMounted,
    required this.open,
    required this.close,
    required this.focus,
    required this.clear,
  });
  final bool Function() isMounted;
  final VoidCallback open;
  final VoidCallback close;
  final VoidCallback focus;
  final VoidCallback clear;
  final Object _owner = Object();
  ItemDropperController? _controller;
  int _generation = 0;
  bool _active = false;
  bool _disposed = false;

  void update(ItemDropperController? controller) {
    if (_disposed) return;
    if (!identical(_controller, controller)) _controller?.detach(_owner);
    _controller = controller;
    _active = true;
    final generation = ++_generation;
    if (controller == null) return;
    void attach() {
      if (_disposed || !_active || !isMounted() || generation != _generation) {
        return;
      }
      controller.attach(
        _owner,
        open: open,
        close: close,
        focus: focus,
        clear: clear,
      );
    }

    if (controller.isAttached) {
      // A keyed replacement may mount before its predecessor deactivates.
      afterFrame(
        () => !_disposed && _active && isMounted() && generation == _generation,
        attach,
      );
    } else {
      attach();
    }
  }

  void deactivate() {
    _active = false;
    _generation++;
    _controller?.detach(_owner);
  }

  void dispose() {
    deactivate();
    _disposed = true;
    _controller = null;
  }
}
