import 'package:flutter/foundation.dart';
import 'package:item_dropper/src/common/after_frame.dart';
import 'package:flutter/widgets.dart';

import '../common/item_dropper_item.dart';
import 'multi_select_focus_manager.dart';

/// Stable identity for a selected chip, including duplicate item values.
class MultiSelectChipKey extends ValueKey<(Object?, int)> {
  const MultiSelectChipKey(Object? value, int occurrence)
    : super((value, occurrence));
}

/// Builds keys in the same order as the selected items.
List<MultiSelectChipKey> multiSelectChipKeys<T>(
  Iterable<ItemDropperItem<T>> items,
) {
  final occurrences = <Object?, int>{};
  return items
      .map((item) {
        final occurrence = occurrences.update(
          item.value,
          (count) => count + 1,
          ifAbsent: () => 0,
        );
        return MultiSelectChipKey(item.value, occurrence);
      })
      .toList(growable: false);
}

/// Owns the FocusNodes used by selected-item chips.
class MultiSelectChipFocusNodeController {
  final Map<MultiSelectChipKey, FocusNode> _nodesByKey = {};
  List<MultiSelectChipKey> _keysByIndex = const [];

  List<MultiSelectChipKey> _preparedKeys = const [];
  MultiSelectFocusTarget? _lastFocusTarget;
  Object? _preparedManager;
  bool? _preparedEnabled;
  int _focusGeneration = 0;

  /// Prepares keyed nodes and applies a changed logical chip target after layout.
  /// A later selection/enable/target update cancels the pending request.
  List<FocusNode> prepareForField<T>({
    required List<MultiSelectChipKey> keys,
    required bool enabled,
    required MultiSelectFocusManager<T> manager,
    required bool Function() isMounted,
  }) {
    final nodes = [for (final key in keys) nodeForKey(key, enabled: enabled)];
    final target = enabled ? manager.focusTarget : null;
    final changed =
        target != _lastFocusTarget ||
        !listEquals(keys, _preparedKeys) ||
        !identical(manager, _preparedManager) ||
        enabled != _preparedEnabled;
    if (!changed) return nodes;
    _preparedKeys = List.of(keys);
    _preparedManager = manager;
    _preparedEnabled = enabled;
    _lastFocusTarget = target;
    final generation = ++_focusGeneration;
    if (target is ChipMultiSelectFocusTarget && target.index < nodes.length) {
      final node = nodes[target.index];
      afterFrame(
        () =>
            generation == _focusGeneration &&
            isMounted() &&
            manager.focusTarget == target,
        () {
          if (node.canRequestFocus && !node.hasFocus) node.requestFocus();
        },
      );
    }
    return nodes;
  }

  int get count => _nodesByKey.length;

  bool containsIndex(int index) =>
      index >= 0 &&
      index < _keysByIndex.length &&
      _nodesByKey.containsKey(_keysByIndex[index]);

  FocusNode nodeForIndex(int index, {required bool enabled}) {
    assert(index >= 0 && index < _keysByIndex.length);
    return nodeForKey(_keysByIndex[index], enabled: enabled);
  }

  FocusNode nodeForKey(MultiSelectChipKey key, {required bool enabled}) {
    final node = _nodesByKey.putIfAbsent(
      key,
      () => FocusNode(skipTraversal: false, canRequestFocus: enabled),
    );

    if (node.canRequestFocus != enabled) {
      node.canRequestFocus = enabled;
    }

    return node;
  }

  /// Updates chip order and disposes removed nodes after the current frame.
  void retainKeys(Iterable<MultiSelectChipKey> keys) {
    _keysByIndex = List.unmodifiable(keys);
    final retainedKeys = _keysByIndex.toSet();
    final obsoleteNodes = _nodesByKey.entries
        .where((entry) => !retainedKeys.contains(entry.key))
        .toList();
    if (obsoleteNodes.isEmpty) return;

    afterFrame(() => _nodesByKey.isNotEmpty, () {
      for (final entry in obsoleteNodes) {
        if (_keysByIndex.contains(entry.key) ||
            !identical(_nodesByKey[entry.key], entry.value)) {
          continue;
        }
        _nodesByKey.remove(entry.key);
        entry.value.dispose();
      }
    });
  }

  void dispose() {
    ++_focusGeneration;
    _preparedKeys = const [];
    _preparedManager = null;
    for (final node in _nodesByKey.values) {
      node.dispose();
    }
    _nodesByKey.clear();
    _keysByIndex = const [];
  }
}
