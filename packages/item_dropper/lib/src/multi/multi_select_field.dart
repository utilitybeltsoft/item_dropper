import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_field_configuration.dart';
import '../common/item_dropper_field_layout.dart';
import '../common/item_dropper_item.dart';
import '../common/item_dropper_localizations.dart';
import '../common/item_dropper_suffix_icons.dart';
import '../common/item_dropper_text_styles.dart';
import 'multi_select_constants.dart';
import 'multi_select_chip.dart';
import 'multi_select_focus_manager.dart';
import 'multi_select_chip_layout_controller.dart';
import 'multi_select_layout_calculator.dart';
import 'multi_select_chip_focus_node_controller.dart';
import 'smartwrap.dart';

/// Composes field/chip layout using externally owned measurement/focus controllers.
/// Selection, filtering, and popup lifecycle remain behind event callbacks.
class MultiSelectField<T> extends StatefulWidget {
  const MultiSelectField({
    super.key,
    required this.configuration,
    required this.selectedItems,
    required this.fieldKey,
    required this.decoration,
    this.chipDecoration,
    required this.inputFocusNode,
    required this.textController,
    required this.focusManager,
    required this.layoutController,
    required this.chipFocusNodes,
    required this.isDropdownShowing,
    required this.onTap,
    this.suffixIcons,
    required this.onRemoveChip,
    required this.onSearchChanged,
    required this.onSubmit,

    this.searchButton,
    this.typingEnabled = true,
    required this.onLayoutChanged,
  });
  final Widget? searchButton;
  final bool typingEnabled;
  final VoidCallback onLayoutChanged;
  final ItemDropperFieldConfiguration configuration;
  final List<ItemDropperItem<T>> selectedItems;
  final GlobalKey fieldKey;
  final BoxDecoration decoration;
  final BoxDecoration? chipDecoration;

  final FocusNode inputFocusNode;
  final TextEditingController textController;
  final MultiSelectFocusManager<T> focusManager;
  final MultiSelectChipLayoutController layoutController;
  final MultiSelectChipFocusNodeController chipFocusNodes;
  final bool isDropdownShowing;
  final VoidCallback onTap;
  final ItemDropperSuffixIcons? suffixIcons;
  final ValueChanged<ItemDropperItem<T>> onRemoveChip;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSubmit;
  @override
  State<MultiSelectField<T>> createState() => _MultiSelectFieldState<T>();
}

class _MultiSelectFieldState<T> extends State<MultiSelectField<T>> {
  late List<FocusNode> _chipNodes;
  void _onChipMeasured() {
    if (!mounted) return;
    setState(() {});
    widget.onLayoutChanged();
  }

  @override
  void initState() {
    super.initState();
    _prepareChipNodes();
  }

  @override
  void didUpdateWidget(covariant MultiSelectField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.layoutController.updateChips(
      oldWidget.selectedItems,
      widget.selectedItems,
    );
    _prepareChipNodes();
  }

  void _prepareChipNodes() {
    _chipNodes = widget.chipFocusNodes.prepareForField(
      keys: multiSelectChipKeys(widget.selectedItems),
      enabled: widget.configuration.enabled,
      manager: widget.focusManager,
      isMounted: () => mounted,
    );
  }

  // Preserve the editable subtree as chips are inserted, removed, or reordered.
  final GlobalKey _textFieldKey = GlobalKey();
  final GlobalKey _wrapKey = GlobalKey();
  ItemDropperLocalizations get _localizations =>
      widget.configuration.localizations ?? ItemDropperLocalizations.english;
  @override
  Widget build(BuildContext context) => _buildInputField();

  double get _textLineHeight =>
      MultiSelectLayoutCalculator.measureTextLineHeight(
        context,
        widget.configuration.style.fieldTextStyle,
      );

  double _rowHeight(double lineHeight, double minimum) {
    var height = math.max(lineHeight, minimum);
    if (widget.selectedItems.isNotEmpty) {
      height = math.max(
        height,
        widget.layoutController.chipHeight(
          fontSize: widget.configuration.style.fieldTextStyle?.fontSize,
        ),
      );
    }
    return height;
  }

  Widget _buildInputField() {
    final metrics = widget.configuration.metrics(context);
    final controlSize = metrics.controlSize;
    final verticalPadding = widget.selectedItems.isEmpty
        ? metrics.verticalPadding
        : MultiSelectConstants.kSelectedChipGutter * metrics.scale;
    final padding = EdgeInsets.fromLTRB(
      MultiSelectConstants.kContainerPaddingLeft,
      verticalPadding,
      MultiSelectConstants.kContainerPaddingRight,
      verticalPadding,
    );
    final lineHeight = _textLineHeight;
    final firstRowHeight = _rowHeight(
      lineHeight,
      metrics.contentHeight - padding.vertical,
    );
    final direction = Directionality.of(context);
    final chipKeys = multiSelectChipKeys(widget.selectedItems);
    final controlTop = (firstRowHeight + padding.vertical - controlSize) / 2;

    return GestureDetector(
      onTap: widget.configuration.enabled ? widget.onTap : null,
      child: Container(
        key: widget.fieldKey,
        width: widget.configuration.sizing.width,
        // Let content determine height naturally to prevent overflow
        decoration: widget.decoration,
        child: ItemDropperFieldLayout.constrainContent(
          metrics.contentHeight,
          Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: padding,
                child: SmartWrapWithFlexibleLast(
                  key: _wrapKey,
                  spacing: MultiSelectConstants.kChipSpacing,
                  runSpacing: MultiSelectConstants.kChipSpacing,
                  firstRowStartInset: widget.searchButton == null
                      ? 0
                      : controlSize + 10,
                  firstRowEndInset: widget.suffixIcons?.width ?? 0,
                  firstRowMinHeight: firstRowHeight,
                  children: [
                    // Selected chips
                    ...widget.selectedItems.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return Container(
                        key: chipKeys[index],
                        child: MultiSelectChip<T>(
                          item: item,
                          index: index,
                          rowKey: widget.layoutController.rowKeyFor(
                            chipKeys[index],
                          ),
                          focusNode: _chipNodes[index],
                          configuration: widget.configuration,
                          decoration: widget.chipDecoration,
                          focusManager: widget.focusManager,
                          layoutController: widget.layoutController,
                          onRemove: widget.onRemoveChip,
                          onMeasured: _onChipMeasured,
                        ),
                      );
                    }),
                    _buildTextFieldChip(
                      double.infinity,
                      firstRowHeight,
                      lineHeight,
                    ),
                  ],
                ),
              ),
              if (widget.searchButton != null)
                PositionedDirectional(
                  start: 5,
                  top: controlTop,
                  child: widget.searchButton!,
                ),
              if (widget.suffixIcons case final icons?)
                PositionedDirectional(
                  top: controlTop,
                  end: direction == TextDirection.ltr
                      ? padding.right
                      : padding.left,
                  child: icons,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFieldChip(
    double width,
    double chipHeight,
    double lineHeight,
  ) {
    final input = IgnorePointer(
      ignoring: !widget.configuration.enabled,
      child: Semantics(
        label: _localizations.multiSelectFieldLabel,
        textField: true,
        expanded: widget.configuration.enabled && widget.isDropdownShowing,
        child: TextField(
          textAlignVertical: TextAlignVertical.center,
          controller: widget.textController,
          focusNode: widget.inputFocusNode,
          readOnly: !widget.typingEnabled,
          showCursor: widget.typingEnabled,
          enableInteractiveSelection: widget.typingEnabled,
          style: ItemDropperTextStyles.field(
            theme: Theme.of(context),
            enabled: widget.configuration.enabled,
            style: widget.configuration.style.fieldTextStyle,
          ),
          decoration: InputDecoration(
            isDense: true,
            // Keep the input's full tap/semantics height while centering its
            // actual scaled text line. The row already reserves suffix width.
            contentPadding: EdgeInsets.symmetric(
              vertical: (chipHeight - lineHeight).clamp(0, double.infinity) / 2,
            ),
            border: InputBorder.none,
            hintText: widget.configuration.hintText,
          ),
          onChanged: widget.onSearchChanged,
          onSubmitted: (value) => widget.onSubmit(),
          enabled: widget.configuration.enabled,
          // Ensure TextField can receive focus
          autofocus: false,
          onTap: widget.onTap,
        ), // Close TextField
      ), // Close Semantics
    );
    return SizedBox(
      key: _textFieldKey,
      width: width,
      child: ItemDropperFieldLayout.constrainContent(chipHeight, input),
    );
  }
}
