import 'package:item_dropper/src/common/after_frame.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

/// Resolves omitted field widths and reports subsequent layout changes.
class ItemDropperFieldLayout extends StatelessWidget {
  const ItemDropperFieldLayout({
    super.key,
    required this.width,
    required this.onSizeChanged,
    required this.child,
  });

  final double? width;
  final VoidCallback onSizeChanged;
  final Widget child;

  /// Center the field or editable chip while allowing taller content to grow.
  static Widget constrainContent(double minHeight, Widget child) =>
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Align(widthFactor: 1, heightFactor: 1, child: child),
      );

  @override
  Widget build(
    BuildContext context,
  ) => NotificationListener<SizeChangedLayoutNotification>(
    onNotification: (_) {
      afterFrame(() => context.mounted, onSizeChanged);
      return true;
    },
    child: SizeChangedLayoutNotifier(
      // Keep the same element/render-object path in both width modes. A
      // LayoutBuilder here would reject intrinsic measurement in AlertDialog.
      child: _FieldWidth(fillParent: width == null, child: child),
    ),
  );
}

class _FieldWidth extends SingleChildRenderObjectWidget {
  const _FieldWidth({required this.fillParent, required super.child});

  final bool fillParent;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFieldWidth(fillParent);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFieldWidth renderObject,
  ) {
    renderObject.fillParent = fillParent;
  }
}

/// Reuses Flutter's intrinsic/dry sizing while filling bounded parents only
/// for automatic widths. Explicit widths remain the field child's responsibility.
class _RenderFieldWidth extends RenderConstrainedBox {
  _RenderFieldWidth(bool fillParent)
    : _fillParent = fillParent,
      super(additionalConstraints: _widthConstraints(fillParent));

  bool _fillParent;

  static const double _unboundedFallbackWidth = 240;

  static BoxConstraints _widthConstraints(bool fillParent) => fillParent
      ? const BoxConstraints.tightFor(width: double.infinity)
      : const BoxConstraints();

  set fillParent(bool value) {
    _fillParent = value;
    additionalConstraints = _widthConstraints(value);
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_constraintsFor(constraints), parentUsesSize: true);
    size = constraints.constrain(child.size);
  }

  BoxConstraints _constraintsFor(BoxConstraints constraints) {
    if (_fillParent && !constraints.hasBoundedWidth) {
      return const BoxConstraints.tightFor(width: _unboundedFallbackWidth)
          .enforce(constraints);
    }
    return _widthConstraints(_fillParent).enforce(constraints);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    return child == null
        ? constraints.smallest
        : constraints.constrain(
            child.computeDryLayout(_constraintsFor(constraints)),
          );
  }
}
