import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_constants.dart';
import 'dropdown_position_calculator.dart';
import 'item_dropper_overlay_content.dart';

/// Positions dropdown content relative to the input field.
class ItemDropperOverlayBuilder {
  const ItemDropperOverlayBuilder._();

  /// Builds a dropdown overlay with caller-provided content.
  static Widget buildContent<T>({
    required BuildContext context,
    required ItemDropperOverlayContent<T> content,
    required double maxDropdownHeight,
    required ScrollController scrollController,
    required LayerLink layerLink,
    double? preferredFieldHeight,
    double? popupWidth,
    double elevation = ItemDropperConstants.kDropdownElevation,
  }) {
    if (content.isEmpty) return const SizedBox.shrink();

    final inputBox = context.findRenderObject();
    if (inputBox is! RenderBox || !inputBox.hasSize) {
      return const SizedBox.shrink();
    }

    final double inputFieldHeight =
        preferredFieldHeight ?? inputBox.size.height;
    final double actualFieldWidth = inputBox.size.width;
    final double adjustedMaxHeight = content.maxHeightFor(maxDropdownHeight);

    final DropdownPositionResult position =
        DropdownPositionCalculator.calculate(
          context: context,
          inputBox: inputBox,
          inputFieldHeight: inputFieldHeight,
          maxDropdownHeight: adjustedMaxHeight,
        );

    final media = MediaQuery.of(context);
    final horizontal = DropdownPositionCalculator.calculateHorizontalPlacement(
      fieldLeft: inputBox.localToGlobal(Offset.zero).dx,
      fieldWidth: actualFieldWidth,
      requestedWidth: popupWidth ?? actualFieldWidth,
      windowWidth: media.size.width,
      padding: media.padding,
      viewInsets: media.viewInsets,
      direction: Directionality.of(context),
    );

    return CompositedTransformFollower(
      key: ValueKey<String>('follower_$actualFieldWidth'),
      link: layerLink,
      showWhenUnlinked: false,
      // Above-field content can be shorter than its maximum (e.g. a message).
      // Anchor its actual bottom edge to the field instead of guessing height.
      followerAnchor: position.shouldShowBelow
          ? Alignment.topLeft
          : Alignment.bottomLeft,
      offset: Offset(
        horizontal.offsetX,
        position.shouldShowBelow
            ? position.offset.dy
            : -ItemDropperConstants.kDropdownMargin,
      ),
      child: SizedBox(
        width: horizontal.width,
        // Preserve field focus and filtering until the popup tap commits.
        child: TextFieldTapRegion(
          child: FocusScope(
            canRequestFocus: false,
            child: Material(
              elevation: elevation,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: position.constrainedMaxHeight,
                ),
                child: DefaultTextStyle(
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                    fontSize: ItemDropperConstants.kDropdownItemFontSize,
                  ),
                  child: content.build(context, scrollController),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
