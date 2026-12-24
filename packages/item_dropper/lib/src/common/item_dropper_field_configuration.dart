import 'package:material_ui/material_ui.dart';

import 'item_dropper_localizations.dart';
import 'item_dropper_sizing.dart';
import 'item_dropper_style.dart';

/// Inputs required to render a dropdown field, independent of its widget API.
class ItemDropperFieldConfiguration {
  const ItemDropperFieldConfiguration({
    required this.sizing,
    required this.style,
    required this.enabled,
    required this.hintText,
    required this.localizations,
    required this.showDropdownPositionIcon,
    required this.showClearButton,
  });

  final ItemDropperSizing sizing;
  final ItemDropperStyle style;
  final bool enabled;
  final String? hintText;
  final ItemDropperLocalizations? localizations;
  final bool showDropdownPositionIcon;
  final bool showClearButton;

  ItemDropperMetrics metrics(BuildContext context) => ItemDropperMetrics(
    baseContentHeight: sizing.baseContentHeight,
    style: style.fieldTextStyle,
    scaler: MediaQuery.textScalerOf(context),
  );
}
