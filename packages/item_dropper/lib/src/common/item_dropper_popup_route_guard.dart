import 'package:item_dropper/src/common/after_frame.dart';

import 'dart:async';

import 'package:flutter/widgets.dart';

/// Separates an active data/selection session from permission to open its popup.
/// Focus restoration and entrance animations must not open menus on their own.
class ItemDropperPopupRouteGuard {
  ModalRoute<dynamic>? _route;
  bool _wasCurrent = false;
  bool _ready = false;
  bool _disposed = false;
  int _generation = 0;

  bool get isActive => !_disposed && (_route?.isActive ?? true);

  bool get canOpen =>
      isActive &&
      _ready &&
      (_route?.isCurrent ?? true) &&
      (_route?.animation?.status ?? AnimationStatus.completed) ==
          AnimationStatus.completed;

  /// Call from didChangeDependencies to observe the nearest route's status.
  void update(BuildContext context) {
    final route = ModalRoute.of(context);
    final current = route?.isCurrent ?? true;
    if (identical(route, _route) && current == _wasCurrent) return;
    _route = route;
    _wasCurrent = current;
    _ready = false;
    final generation = ++_generation;
    if (!current) return;
    afterFrame(() => !_disposed && generation == _generation && isActive, () {
      // Let focus changes queued by this frame settle before opening is allowed.
      scheduleMicrotask(() {
        if (_disposed || generation != _generation || !isActive) return;
        _ready = _route?.isCurrent ?? true;
      });
    });
  }

  void dispose() {
    _disposed = true;
    _generation++;
    _ready = false;
  }
}
