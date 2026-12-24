import 'package:material_ui/material_ui.dart';

import 'item_dropper_constants.dart';
import 'item_dropper_field_configuration.dart';
import 'item_dropper_localizations.dart';

/// Clear and arrow controls share the space reserved by either field layout.
class ItemDropperSuffixIcons extends StatelessWidget {
  const ItemDropperSuffixIcons({
    super.key,
    required this.configuration,
    required this.controlSize,
    required this.isDropdownShowing,
    required this.onClearPressed,
    required this.onArrowPressed,
  });

  final ItemDropperFieldConfiguration configuration;
  final double controlSize;
  final bool isDropdownShowing;
  final VoidCallback onClearPressed;
  final VoidCallback onArrowPressed;

  double get width =>
      controlSize *
      ((configuration.showClearButton ? 1 : 0) +
          (configuration.showDropdownPositionIcon ? 1 : 0));

  BoxConstraints get constraints =>
      BoxConstraints.tightFor(width: width, height: controlSize);

  @override
  Widget build(BuildContext context) {
    final labels =
        configuration.localizations ?? ItemDropperLocalizations.english;
    final colors = Theme.of(context).colorScheme;
    final color = configuration.enabled
        ? colors.onSurfaceVariant
        : colors.onSurface.withValues(alpha: 0.38);

    Widget button(IconData icon, String tooltip, VoidCallback onPressed) =>
        SizedBox.square(
          dimension: controlSize,
          child: IconButton(
            tooltip: tooltip,
            icon: Icon(
              icon,
              size: ItemDropperConstants.kIconSize,
              color: color,
            ),
            iconSize: ItemDropperConstants.kIconSize,
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tightFor(
              width: controlSize,
              height: controlSize,
            ),
            onPressed: configuration.enabled ? onPressed : null,
          ),
        );

    return SizedBox(
      width: width,
      height: controlSize,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (configuration.showClearButton)
            button(Icons.clear, labels.clearButtonLabel, onClearPressed),
          if (configuration.showDropdownPositionIcon)
            button(
              isDropdownShowing ? Icons.arrow_drop_up : Icons.arrow_drop_down,
              isDropdownShowing
                  ? labels.closeDropdownLabel
                  : labels.openDropdownLabel,
              onArrowPressed,
            ),
        ],
      ),
    );
  }
}
