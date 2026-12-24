import 'package:material_ui/material_ui.dart';

import '../common/item_dropper_item.dart';
import '../common/item_dropper_localizations.dart';

/// Shared confirmation and deletion lifecycle for both dropdown widgets.
class ItemDropperDeletionHandler {
  const ItemDropperDeletionHandler._();

  /// [canDelete] must read the current widget's mount state, enabled state,
  /// and callback availability. Recheck it after confirmation and each parent
  /// callback so a pending dialog cannot mutate an inactive dropdown.
  /// [isItemCurrent] revalidates the target before changing selection or calling
  /// the parent. It is not checked after deletion, which normally removes it.
  static Future<void> confirmAndDelete<T>({
    required BuildContext context,
    required ItemDropperItem<T> item,
    required ItemDropperLocalizations localizations,
    required bool Function() canDelete,
    required VoidCallback removeFromSelection,
    required void Function(ItemDropperItem<T>) onDeleteItem,
    required VoidCallback refreshItems,
    bool Function()? isItemCurrent,
  }) async {
    bool canApply() =>
        canDelete() &&
        item is! ItemDropperAddAction &&
        item is! ItemDropperGroupHeader &&
        item.isEnabled &&
        item.isDeletable &&
        (isItemCurrent?.call() ?? true);
    if (!canApply()) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(localizations.formatDeleteDialogTitle(item.label)),
        content: Text(localizations.deleteDialogContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(localizations.deleteDialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(localizations.deleteDialogDelete),
          ),
        ],
      ),
    );

    if (confirmed != true || !canApply()) return;
    removeFromSelection();
    if (!canApply()) return;
    onDeleteItem(item);
    if (!canDelete()) return;
    refreshItems();
  }
}
