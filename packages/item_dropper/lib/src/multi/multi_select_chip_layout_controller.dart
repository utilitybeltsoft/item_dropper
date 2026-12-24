import 'package:flutter/foundation.dart';
import 'package:item_dropper/src/common/after_frame.dart';
import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_item.dart';
import 'multi_select_chip_focus_node_controller.dart';

import 'package:item_dropper/src/multi/multi_select_constants.dart';
import 'package:item_dropper/src/multi/multi_select_layout_calculator.dart';

/// Coordinates measured chip layout values for the multi-select input.
class MultiSelectChipLayoutController {
  double? _chipHeight;
  double? _chipTextCenter;
  double? _lastContainerHeight;
  bool _chipMeasurementScheduled = false;
  final Map<GlobalKey, _PendingChipMeasurement> _pendingChipMeasurements = {};
  final Map<GlobalKey, _ChipMeasurement> _chipMeasurements = {};

  final Map<MultiSelectChipKey, GlobalKey> _rowKeys = {};

  GlobalKey rowKeyFor(MultiSelectChipKey key) =>
      _rowKeys.putIfAbsent(key, GlobalKey.new);

  /// Selection changes invalidate geometry while surviving chips retain keys.
  void updateChips<T>(
    List<ItemDropperItem<T>> previous,
    List<ItemDropperItem<T>> current,
  ) {
    if (!listEquals(previous, current)) invalidateChipMeasurements();
    final retained = multiSelectChipKeys(current).toSet();
    _rowKeys.removeWhere((key, _) => !retained.contains(key));
  }

  bool get hasMeasuredChip => _chipHeight != null;

  /// Re-measure when an opted-in field changes typography or text scaling.
  void invalidateChipMeasurements() {
    _chipHeight = null;
    _chipTextCenter = null;
    _pendingChipMeasurements.clear();
    _chipMeasurements.clear();
  }

  double chipHeight({required double? fontSize}) {
    return _chipHeight ??
        MultiSelectLayoutCalculator.calculateTextFieldHeight(
          fontSize: fontSize,
          chipVerticalPadding: MultiSelectConstants.kChipVerticalPadding,
        );
  }

  ({double top, double bottom}) textFieldPadding({
    required double chipHeight,
    required double fontSize,
  }) {
    final double textLineHeight =
        fontSize * MultiSelectConstants.kTextLineHeightMultiplier;
    final double chipTextCenter =
        _chipTextCenter ?? _fallbackChipTextCenter(textLineHeight);

    final double top =
        chipTextCenter -
        (textLineHeight / 2.0) -
        MultiSelectConstants.kTextFieldPaddingOffset;
    final double bottom = chipHeight - textLineHeight - top;

    return (top: top, bottom: bottom);
  }

  void scheduleChipMeasurement({
    required BuildContext context,
    required GlobalKey rowKey,
    Object layoutSignature = 'default',
    required bool Function() isMounted,
    VoidCallback onChanged = _noop,
  }) {
    final previousMeasurement = _chipMeasurements[rowKey];
    if (previousMeasurement?.layoutSignature == layoutSignature) return;

    _pendingChipMeasurements[rowKey] = _PendingChipMeasurement(
      context: context,
      rowKey: rowKey,
      layoutSignature: layoutSignature,
      isMounted: isMounted,
      onChanged: onChanged,
    );

    if (_chipMeasurementScheduled) return;

    _chipMeasurementScheduled = true;
    WidgetsBinding.instance.ensureVisualUpdate();
    afterFrame(() => _chipMeasurementScheduled, () {
      _chipMeasurementScheduled = false;

      final measurements = _pendingChipMeasurements.values.toList();
      _pendingChipMeasurements.clear();
      var changed = false;
      VoidCallback? onChanged;

      for (final measurement in measurements) {
        if (!measurement.isMounted() || !measurement.context.mounted) continue;
        final RenderBox? chipBox =
            measurement.context.findRenderObject() as RenderBox?;
        final RenderBox? rowBox =
            measurement.rowKey.currentContext?.findRenderObject() as RenderBox?;
        if (chipBox == null || rowBox == null) continue;
        _chipMeasurements[measurement.rowKey] = _ChipMeasurement(
          layoutSignature: measurement.layoutSignature,
          height: chipBox.size.height,
          textCenter:
              MultiSelectConstants.kChipVerticalPadding +
              (rowBox.size.height / 2),
        );
        changed = true;
        onChanged = measurement.onChanged;
      }
      if (!changed) return;
      final previousHeight = _chipHeight;
      final previousCenter = _chipTextCenter;
      final tallest = _chipMeasurements.values.reduce(
        (a, b) => a.height >= b.height ? a : b,
      );
      _chipHeight = tallest.height;
      _chipTextCenter = tallest.textCenter;
      if (previousHeight != _chipHeight || previousCenter != _chipTextCenter) {
        onChanged?.call();
      }
    });
  }

  void scheduleContainerHeightMeasurement({
    required BuildContext? fieldContext,
    required bool Function() isMounted,
    required bool Function() isOverlayShowing,
    required VoidCallback onHeightChanged,
  }) {
    if (fieldContext == null) return;

    afterFrame(() => isMounted() && fieldContext.mounted, () {
      final RenderBox? containerBox =
          fieldContext.findRenderObject() as RenderBox?;
      if (containerBox == null) return;

      final double newContainerHeight = containerBox.size.height;
      final bool heightChanged =
          _lastContainerHeight != null &&
          _lastContainerHeight != newContainerHeight;

      _lastContainerHeight = newContainerHeight;

      if (heightChanged && isOverlayShowing()) {
        onHeightChanged();
      }
    });
  }

  double _fallbackChipTextCenter(double textLineHeight) {
    final double rowContentHeight =
        textLineHeight > MultiSelectConstants.kIconHeight
        ? textLineHeight
        : MultiSelectConstants.kIconHeight;

    return MultiSelectConstants.kChipVerticalPadding + (rowContentHeight / 2.0);
  }

  static void _noop() {}
}

class _PendingChipMeasurement {
  final BuildContext context;
  final GlobalKey rowKey;
  final Object layoutSignature;
  final bool Function() isMounted;
  final VoidCallback onChanged;

  const _PendingChipMeasurement({
    required this.context,
    required this.rowKey,
    required this.layoutSignature,
    required this.isMounted,
    required this.onChanged,
  });
}

class _ChipMeasurement {
  final Object layoutSignature;
  final double height;
  final double textCenter;

  const _ChipMeasurement({
    required this.layoutSignature,
    required this.height,
    required this.textCenter,
  });
}
