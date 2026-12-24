import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/item_dropper_item.dart';
import 'package:item_dropper/src/multi/multi_select_chip_focus_node_controller.dart';

void main() {
  group('MultiSelectChipFocusNodeController', () {
    late MultiSelectChipFocusNodeController controller;

    setUp(() {
      controller = MultiSelectChipFocusNodeController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('reuses focus node for the same chip key', () {
      const key = MultiSelectChipKey('a', 0);
      final first = controller.nodeForKey(key, enabled: true);
      final second = controller.nodeForKey(key, enabled: true);

      expect(second, same(first));
      expect(controller.count, 1);
    });

    test('keys follow chip values when their order changes', () {
      const firstKey = MultiSelectChipKey('first', 0);
      const secondKey = MultiSelectChipKey('second', 0);
      final firstNode = controller.nodeForKey(firstKey, enabled: true);
      final secondNode = controller.nodeForKey(secondKey, enabled: true);

      controller.retainKeys([secondKey, firstKey]);

      expect(controller.nodeForIndex(0, enabled: true), same(secondNode));
      expect(controller.nodeForIndex(1, enabled: true), same(firstNode));
      expect(controller.count, 2);
    });

    test('updates canRequestFocus when enabled changes', () {
      const key = MultiSelectChipKey('a', 0);
      final node = controller.nodeForKey(key, enabled: true);

      expect(node.canRequestFocus, isTrue);

      final updated = controller.nodeForKey(key, enabled: false);

      expect(updated, same(node));
      expect(updated.canRequestFocus, isFalse);
    });

    testWidgets('defers removed-node disposal until after the frame', (
      tester,
    ) async {
      const removedKey = MultiSelectChipKey('removed', 0);
      const retainedKey = MultiSelectChipKey('retained', 0);
      final removed = controller.nodeForKey(removedKey, enabled: true);
      controller.nodeForKey(retainedKey, enabled: true);
      controller.retainKeys([retainedKey]);

      expect(() => removed.addListener(() {}), returnsNormally);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(controller.count, 1);
      expect(() => removed.addListener(() {}), throwsFlutterError);
    });

    test('retains only current chip keys', () {
      const first = MultiSelectChipKey('first', 0);
      const removed = MultiSelectChipKey('removed', 0);
      const last = MultiSelectChipKey('last', 0);
      controller.nodeForKey(first, enabled: true);
      controller.nodeForKey(removed, enabled: true);
      controller.nodeForKey(last, enabled: true);

      controller.retainKeys([first, last]);

      expect(controller.containsIndex(0), isTrue);
      expect(controller.containsIndex(1), isTrue);
      expect(controller.count, 3); // Removed node is kept through this frame.
    });

    test('dispose clears all tracked nodes', () {
      controller.nodeForKey(const MultiSelectChipKey('a', 0), enabled: true);
      controller.nodeForKey(const MultiSelectChipKey('b', 0), enabled: true);

      controller.dispose();

      expect(controller.count, 0);
    });
  });

  test('chip keys distinguish duplicate values by occurrence', () {
    const first = ItemDropperItem<String>(value: 'a', label: 'A');
    const second = ItemDropperItem<String>(value: 'a', label: 'A again');

    expect(multiSelectChipKeys([first, second]), [
      const MultiSelectChipKey('a', 0),
      const MultiSelectChipKey('a', 1),
    ]);
  });
}
