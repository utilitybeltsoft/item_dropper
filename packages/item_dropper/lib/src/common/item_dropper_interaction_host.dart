import 'package:flutter/widgets.dart';

import 'item_dropper_item.dart';
import 'item_dropper_search.dart';
import 'item_dropper_search_controller.dart';
import 'item_dropper_typing_mode.dart';

/// Live lifecycle and policy access. Controllers cannot access the widget or
/// invoke State.setState directly through this interface.
abstract interface class ItemDropperInteractionHost<T> {
  bool get isMounted;
  bool get isEnabled;
  bool get canOpenPopup;
  ItemDropperTypingMode get typingMode;
  ItemDropperSearch<T>? get searchPolicy;
  ItemDropperSearchController<T> get searchController;
  void rebuild(VoidCallback update);
  void requestRebuild();
  void clearHighlights();
  void searchChanged(String value);
}

/// Current list and geometry inputs needed by single-select interaction.
abstract interface class SingleSelectInteractionModel<T> {
  List<ItemDropperRow<T>> get sourceItems;
  List<ItemDropperRow<T>> get filteredItems;
  double get itemHeight;
}

/// Selection and filtering operations needed by multi-select interaction.
abstract interface class MultiSelectInteractionModel<T> {
  bool get isAtLimit;
  bool get filteredIsEmpty;
  void removeChip(ItemDropperItem<T> item);
}
