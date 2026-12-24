import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_field_configuration.dart';
import '../common/item_dropper_field_layout.dart';
import '../common/item_dropper_localizations.dart';
import '../common/item_dropper_suffix_icons.dart';
import '../common/item_dropper_text_styles.dart';
import 'single_select_constants.dart';

/// Renders a single-select input from immutable configuration and callbacks.
class SingleSelectField<T> extends StatelessWidget {
  const SingleSelectField({
    super.key,
    required this.configuration,
    required this.fieldKey,
    required this.inputKey,
    required this.textController,
    required this.textScrollController,
    required this.focusNode,
    required this.decoration,
    required this.typingEnabled,
    required this.isDropdownShowing,
    required this.onTap,
    required this.onChanged,
    required this.onSubmitted,
    this.suffixIcons,
    this.searchButton,
  });
  final ItemDropperFieldConfiguration configuration;
  final GlobalKey fieldKey;
  final GlobalKey inputKey;
  final TextEditingController textController;
  final ScrollController textScrollController;
  final FocusNode focusNode;
  final BoxDecoration decoration;
  final bool typingEnabled;
  final bool isDropdownShowing;
  final Widget? searchButton;
  final VoidCallback onTap;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final ItemDropperSuffixIcons? suffixIcons;
  ItemDropperLocalizations get localizations =>
      configuration.localizations ?? ItemDropperLocalizations.english;

  @override
  Widget build(BuildContext context) {
    final metrics = configuration.metrics(context);
    final target = metrics.controlSize;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: configuration.enabled ? onTap : null,
      child: Container(
        key: fieldKey,
        // The configured width includes the border in every sizing mode.
        width: configuration.sizing.width,
        decoration: decoration,
        child: ItemDropperFieldLayout.constrainContent(
          metrics.contentHeight,
          SizedBox(
            width: configuration.sizing.width,
            child: IgnorePointer(
              ignoring: !configuration.enabled,
              child: Semantics(
                label: localizations.singleSelectFieldLabel,
                textField: true,
                expanded: configuration.enabled && isDropdownShowing,
                child: TextField(
                  textAlignVertical: TextAlignVertical.center,
                  key: inputKey,
                  controller: textController,
                  focusNode: focusNode,
                  scrollController: textScrollController,
                  readOnly: !typingEnabled,
                  showCursor: typingEnabled,
                  enableInteractiveSelection: typingEnabled,
                  style: ItemDropperTextStyles.field(
                    theme: Theme.of(context),
                    style: configuration.style.fieldTextStyle,
                    enabled: configuration.enabled,
                  ),
                  onTap: onTap,
                  onSubmitted: onSubmitted,
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    prefixIconConstraints: searchButton != null
                        ? BoxConstraints.tightFor(
                            width: target + 10,
                            height: target,
                          )
                        : null,
                    prefixIcon: searchButton != null
                        ? Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: searchButton,
                          )
                        : null,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: metrics.verticalPadding,
                      horizontal:
                          SingleSelectConstants.kTextFieldHorizontalPadding,
                    ),
                    suffixIconConstraints: suffixIcons?.constraints,
                    suffixIcon: suffixIcons,
                    hintText: configuration.hintText,
                  ), // Close InputDecoration
                ), // Close TextField
              ), // Close Semantics
            ), // Close IgnorePointer
          ), // Close SizedBox
        ),
      ),
    );
  }
}
