import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_field_configuration.dart';
import '../common/item_dropper_item.dart';
import '../common/item_dropper_localizations.dart';
import '../common/item_dropper_text_styles.dart';
import 'multi_select_chip_layout_controller.dart';
import 'multi_select_constants.dart';
import 'multi_select_focus_manager.dart';

/// Renders one selected chip, including its focus, removal and measurement.
class MultiSelectChip<T> extends StatefulWidget {
  const MultiSelectChip({
    super.key,
    required this.item,
    required this.index,
    required this.rowKey,
    required this.focusNode,
    required this.configuration,
    this.decoration,
    required this.focusManager,
    required this.layoutController,
    required this.onRemove,
    required this.onMeasured,
  });

  final ItemDropperItem<T> item;
  final int index;
  final GlobalKey rowKey;
  final FocusNode focusNode;
  final ItemDropperFieldConfiguration configuration;
  final BoxDecoration? decoration;
  final MultiSelectFocusManager<T> focusManager;
  final MultiSelectChipLayoutController layoutController;
  final ValueChanged<ItemDropperItem<T>> onRemove;
  final VoidCallback onMeasured;

  @override
  State<MultiSelectChip<T>> createState() => _MultiSelectChipState<T>();
}

class _MultiSelectChipState<T> extends State<MultiSelectChip<T>> {
  ItemDropperLocalizations get _localizations =>
      widget.configuration.localizations ?? ItemDropperLocalizations.english;

  @override
  Widget build(BuildContext context) {
    final metrics = widget.configuration.metrics(context);
    final isFocused = widget.focusManager.isChipFocused(widget.index);
    final onTap = widget.configuration.enabled
        ? () {
            widget.focusManager.focusChip(widget.index);
            widget.focusNode.requestFocus();
          }
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 100;
        widget.layoutController.scheduleChipMeasurement(
          context: context,
          rowKey: widget.rowKey,
          layoutSignature: (constraints.maxWidth, stacked),
          isMounted: () => mounted,
          onChanged: widget.onMeasured,
        );

        final effectiveDecoration =
            widget.decoration ??
            BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(
                MultiSelectConstants.kChipBorderRadius,
              ),
            );
        final focusedDecoration = isFocused && widget.decoration == null
            ? effectiveDecoration.copyWith(
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                ),
              )
            : effectiveDecoration;
        final label = Padding(
          padding: EdgeInsets.symmetric(vertical: metrics.verticalPadding),
          child: Text(
            widget.item.label,
            style: ItemDropperTextStyles.field(
              theme: Theme.of(context),
              defaultColor: Theme.of(context).colorScheme.onPrimaryContainer,
              style: widget.configuration.style.fieldTextStyle,
              enabled: widget.configuration.enabled,
            ),
          ),
        );

        return Semantics(
          label: _localizations.formatSelectedChipLabel(widget.item.label),
          button: true,
          container: true,
          explicitChildNodes: true,
          enabled: widget.configuration.enabled,
          focused: isFocused,
          onTap: onTap,
          child: Focus(
            focusNode: widget.focusNode,
            includeSemantics: false,
            onKeyEvent: (node, event) =>
                widget.focusManager.handleKeyEvent(event),
            onFocusChange: (hasFocus) {
              if (hasFocus) {
                widget.focusManager.focusChip(widget.index);
              } else if (widget.focusManager.isChipFocused(widget.index)) {
                widget.focusManager.clearChipFocus();
              }
            },
            child: GestureDetector(
              excludeFromSemantics: true,
              onTap: onTap,
              child: Container(
                constraints: BoxConstraints(minHeight: metrics.contentHeight),
                decoration: focusedDecoration,
                padding: EdgeInsets.symmetric(
                  horizontal: stacked
                      ? 0
                      : MultiSelectConstants.kChipHorizontalPadding,
                  vertical: 0,
                ),
                margin: const EdgeInsetsDirectional.only(
                  end: MultiSelectConstants.kChipMarginRight,
                ),
                child: Flex(
                  direction: stacked ? Axis.vertical : Axis.horizontal,
                  key: widget.rowKey,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (stacked)
                      ExcludeSemantics(child: label)
                    else
                      Flexible(child: ExcludeSemantics(child: label)),
                    if (widget.configuration.enabled)
                      Semantics(
                        container: true,
                        label: _localizations.formatRemoveChipButtonLabel(
                          widget.item.label,
                        ),
                        button: true,
                        onTap: () => widget.onRemove(widget.item),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: () => widget.onRemove(widget.item),
                          child: Container(
                            width: metrics.controlSize,
                            height: metrics.controlSize,
                            alignment: Alignment.center,
                            child: Tooltip(
                              message: _localizations
                                  .formatRemoveChipButtonLabel(
                                    widget.item.label,
                                  ),
                              excludeFromSemantics: true,
                              child: ExcludeSemantics(
                                child: Icon(
                                  Icons.close,
                                  size:
                                      MultiSelectConstants.kChipDeleteIconSize,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
