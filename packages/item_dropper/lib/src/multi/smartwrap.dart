import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

/// Wraps chips and gives the final editable child the remaining row width.
class SmartWrapWithFlexibleLast extends MultiChildRenderObjectWidget {
  const SmartWrapWithFlexibleLast({
    super.key,
    required super.children,
    this.spacing = 0,
    this.runSpacing = 0,
    this.minRemainingWidthForSameRow = 100,
    this.firstRowStartInset = 0,
    this.firstRowEndInset = 0,
    this.firstRowMinHeight = 0,
    this.textDirection,
  });

  final double spacing;
  final double runSpacing;
  final double minRemainingWidthForSameRow;

  /// Reserve room for controls on the first row only, in reading order.
  final double firstRowStartInset;
  final double firstRowEndInset;
  final double firstRowMinHeight;
  final TextDirection? textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSmartWrapWithFlexibleLast(
        spacing: spacing,
        runSpacing: runSpacing,
        minRemainingWidthForSameRow: minRemainingWidthForSameRow,
        firstRowStartInset: firstRowStartInset,
        firstRowEndInset: firstRowEndInset,
        firstRowMinHeight: firstRowMinHeight,
        textDirection:
            textDirection ??
            Directionality.maybeOf(context) ??
            TextDirection.ltr,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    final wrap = renderObject as _RenderSmartWrapWithFlexibleLast;
    wrap
      ..spacing = spacing
      ..runSpacing = runSpacing
      ..minRemainingWidthForSameRow = minRemainingWidthForSameRow
      ..firstRowStartInset = firstRowStartInset
      ..firstRowEndInset = firstRowEndInset
      ..firstRowMinHeight = firstRowMinHeight
      ..textDirection =
          textDirection ?? Directionality.maybeOf(context) ?? TextDirection.ltr;
  }
}

class _SmartWrapParentData extends ContainerBoxParentData<RenderBox> {}

class _SmartWrapChildLayout {
  const _SmartWrapChildLayout(this.child, this.x, this.size);
  final RenderBox child;
  final double x;
  final Size size;
}

class _RenderSmartWrapWithFlexibleLast extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SmartWrapParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SmartWrapParentData> {
  _RenderSmartWrapWithFlexibleLast({
    required this._spacing,
    required this._runSpacing,
    required this._minRemainingWidthForSameRow,
    required this._firstRowStartInset,
    required this._firstRowEndInset,
    required this._firstRowMinHeight,
    required this._textDirection,
  });

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsLayout();
  }

  double _spacing;
  set spacing(double value) {
    if (_spacing == value) return;
    _spacing = value;
    markNeedsLayout();
  }

  double _runSpacing;
  set runSpacing(double value) {
    if (_runSpacing == value) return;
    _runSpacing = value;
    markNeedsLayout();
  }

  double _minRemainingWidthForSameRow;
  set minRemainingWidthForSameRow(double value) {
    if (_minRemainingWidthForSameRow == value) return;
    _minRemainingWidthForSameRow = value;
    markNeedsLayout();
  }

  double _firstRowStartInset;
  set firstRowStartInset(double value) {
    if (_firstRowStartInset == value) return;
    _firstRowStartInset = value;
    markNeedsLayout();
  }

  double _firstRowEndInset;
  set firstRowEndInset(double value) {
    if (_firstRowEndInset == value) return;
    _firstRowEndInset = value;
    markNeedsLayout();
  }

  double _firstRowMinHeight;
  set firstRowMinHeight(double value) {
    if (_firstRowMinHeight == value) return;
    _firstRowMinHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SmartWrapParentData) {
      child.parentData = _SmartWrapParentData();
    }
  }

  // Keep dry sizing and actual layout on the same wrapping rules.
  Size _layout(BoxConstraints constraints, {required bool dry}) {
    final fullWidth = constraints.maxWidth;
    var firstRow = true;
    double x = 0;
    double y = 0;
    double rowHeight = _firstRowMinHeight;
    final row = <_SmartWrapChildLayout>[];
    double capacity() => firstRow
        ? math.max(0, fullWidth - _firstRowStartInset - _firstRowEndInset)
        : fullWidth;

    Size measure(RenderBox child, double width) {
      final childConstraints = BoxConstraints(maxWidth: width);
      if (dry) return child.getDryLayout(childConstraints);
      child.layout(childConstraints, parentUsesSize: true);
      return child.size;
    }

    void positionRow() {
      if (dry) return;
      final start = firstRow ? _firstRowStartInset : 0;
      for (final entry in row) {
        final data = entry.child.parentData! as _SmartWrapParentData;
        final logicalX = start + entry.x;
        data.offset = Offset(
          _textDirection == TextDirection.ltr
              ? logicalX
              : fullWidth - logicalX - entry.size.width,
          y + (rowHeight - entry.size.height) / 2,
        );
      }
    }

    void nextRow() {
      positionRow();
      y += rowHeight + _runSpacing;
      firstRow = false;
      x = 0;
      rowHeight = 0;
      row.clear();
    }

    void add(RenderBox child, double childX, Size childSize) {
      row.add(_SmartWrapChildLayout(child, childX, childSize));
      x = childX + childSize.width;
      rowHeight = math.max(rowHeight, childSize.height);
    }

    RenderBox? child = firstChild;
    while (child != null) {
      if (firstRow && capacity() == 0 && fullWidth > 0) nextRow();
      final last = childAfter(child) == null;
      if (last) {
        var childX = row.isEmpty ? 0.0 : x + _spacing;
        if (row.isNotEmpty &&
            capacity() - childX < _minRemainingWidthForSameRow) {
          nextRow();
          childX = 0;
        }
        add(child, childX, measure(child, math.max(0, capacity() - childX)));
      } else {
        var childSize = measure(child, capacity());
        var childX = row.isEmpty ? 0.0 : x + _spacing;
        if (row.isNotEmpty && childX + childSize.width > capacity()) {
          nextRow();
          // A chip moved off the first row can now use the full field width.
          childSize = measure(child, capacity());
          childX = 0;
        }
        add(child, childX, childSize);
      }
      child = childAfter(child);
    }
    positionRow();
    return constraints.constrain(Size(fullWidth, y + rowHeight));
  }

  @override
  void performLayout() {
    size = _layout(constraints, dry: false);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
