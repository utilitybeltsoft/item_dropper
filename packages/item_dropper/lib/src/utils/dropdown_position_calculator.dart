import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_constants.dart';

/// Result of dropdown position calculation
class DropdownPositionResult {
  final bool shouldShowBelow;
  final double constrainedMaxHeight;

  /// Top-left translation for a popup filling [constrainedMaxHeight].
  /// Shrink-wrapped content should instead anchor its bottom edge above the field.
  final Offset offset;

  const DropdownPositionResult({
    required this.shouldShowBelow,
    required this.constrainedMaxHeight,
    required this.offset,
  });
}

/// Horizontal popup bounds relative to the field's left edge.
class DropdownHorizontalPositionResult {
  const DropdownHorizontalPositionResult({
    required this.width,
    required this.offsetX,
  });
  final double width;
  final double offsetX;
}

/// Helper class for calculating dropdown overlay position
class DropdownPositionCalculator {
  /// Fits an explicitly sized popup into the safe viewport. Alignment follows
  /// the field's logical start edge until clamping is needed to keep it visible.
  static DropdownHorizontalPositionResult calculateHorizontalPlacement({
    required double fieldLeft,
    required double fieldWidth,
    required double requestedWidth,
    required double windowWidth,
    required EdgeInsets padding,
    required EdgeInsets viewInsets,
    required TextDirection direction,
  }) {
    final safeLeft = padding.left + viewInsets.left;
    final safeRight = math.max(
      safeLeft,
      windowWidth - padding.right - viewInsets.right,
    );
    final width = math.min(requestedWidth, safeRight - safeLeft);
    final preferredLeft = direction == TextDirection.ltr
        ? fieldLeft
        : fieldLeft + fieldWidth - width;
    final left = preferredLeft.clamp(safeLeft, safeRight - width);
    return DropdownHorizontalPositionResult(
      width: width,
      offsetX: left - fieldLeft,
    );
  }

  /// Calculates the position and constraints for a dropdown overlay
  ///
  /// Uses screen coordinates to accurately determine available space,
  /// accounting for Scrollable viewports and other UI elements.
  static DropdownPositionResult calculate({
    required BuildContext context,
    required RenderBox inputBox,
    required double inputFieldHeight,
    required double maxDropdownHeight,
  }) {
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    return calculateFromGeometry(
      inputFieldScreenPos: inputBox.localToGlobal(Offset.zero),
      inputFieldHeight: inputFieldHeight,
      maxDropdownHeight: maxDropdownHeight,
      windowHeight: mediaQuery.size.height,
      viewInsets: mediaQuery.viewInsets,
      padding: mediaQuery.padding,
    );
  }

  /// Calculates placement from supplied geometry without reading the widget tree.
  ///
  /// Coordinates and dimensions must use the same logical screen coordinate
  /// system. Prefers below when the requested height fits, then above if it fits
  /// there. If neither side fits, uses whichever side has more space.
  /// The follower offset includes the existing dropdown margin, while available
  /// space calculations retain the existing field-edge-based behavior.
  static DropdownPositionResult calculateFromGeometry({
    required Offset inputFieldScreenPos,
    required double inputFieldHeight,
    required double maxDropdownHeight,
    required double windowHeight,
    required EdgeInsets viewInsets,
    required EdgeInsets padding,
  }) {
    final double inputFieldBottomScreen =
        inputFieldScreenPos.dy + inputFieldHeight;

    // Calculate available space using screen coordinates
    double availableSpaceBelow;
    double availableSpaceAbove;

    // Since overlays render globally (not clipped by scrollable viewport),
    // we should use the actual window bounds, not the scrollable viewport bounds
    availableSpaceBelow =
        windowHeight -
        inputFieldBottomScreen -
        viewInsets.bottom -
        padding.bottom;
    availableSpaceAbove = inputFieldScreenPos.dy - padding.top;

    final bool shouldShowBelow =
        availableSpaceBelow >= maxDropdownHeight ||
        (availableSpaceAbove < maxDropdownHeight &&
            availableSpaceBelow > availableSpaceAbove);

    // Constrain max height to available space
    final double constrainedMaxHeight =
        (shouldShowBelow ? availableSpaceBelow : availableSpaceAbove).clamp(
          0.0,
          maxDropdownHeight,
        );

    // Offset for CompositedTransformFollower (relative to input field)
    final Offset offset = shouldShowBelow
        ? Offset(0.0, inputFieldHeight + ItemDropperConstants.kDropdownMargin)
        : Offset(
            0.0,
            -constrainedMaxHeight - ItemDropperConstants.kDropdownMargin,
          );

    return DropdownPositionResult(
      shouldShowBelow: shouldShowBelow,
      constrainedMaxHeight: constrainedMaxHeight,
      offset: offset,
    );
  }
}
