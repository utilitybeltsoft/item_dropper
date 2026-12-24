import 'package:item_dropper/src/common/after_frame.dart';
import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_constants.dart';

/// Schedules single-select scrolling without retaining a widget State.
class SingleSelectScrollCoordinator {
  SingleSelectScrollCoordinator({
    required this.popupController,
    required this.fieldController,
    required this.isMounted,
  });

  final ScrollController popupController;
  final ScrollController fieldController;
  final bool Function() isMounted;
  bool _disposed = false;
  bool get _active => !_disposed && isMounted();

  void resetFieldAfterFrame() {
    afterFrame(() => _active && fieldController.hasClients, () {
      fieldController.jumpTo(0);
    });
  }

  void centerAfterLayout(int index, double Function() rowHeight) {
    if (index < 0) return;
    var attempts = 0;
    void scroll() {
      if (!_active || attempts >= ItemDropperConstants.kMaxScrollRetries) {
        return;
      }
      attempts++;
      if (!popupController.hasClients ||
          !popupController.position.hasContentDimensions) {
        afterFrame(() => _active, scroll);
        return;
      }
      final height = rowHeight();
      final position = popupController.position;
      final offset =
          (index * height - position.viewportDimension / 2 + height / 2).clamp(
            0.0,
            position.maxScrollExtent,
          );
      popupController.jumpTo(offset);
    }

    afterFrame(() => _active, scroll);
  }

  void dispose() {
    _disposed = true;
  }
}
