import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Finds Material UI tooltips, including those excluded from semantics.
///
/// Flutter's built-in byTooltip finder still checks the SDK Tooltip type for
/// tooltips that do not expose semantics, so it cannot find these migrated rows.
Finder byMaterialTooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
  description: 'Material UI tooltip with message "$message"',
);
