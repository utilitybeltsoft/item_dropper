import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/keyboard_navigation_manager.dart';

void main() {
  for (final key in [LogicalKeyboardKey.space, LogicalKeyboardKey.enter]) {
    for (final phase in ['down', 'repeat', 'up']) {
      test('${key.keyLabel} $phase opens only when text input permits it', () {
        var opened = 0;
        final manager = KeyboardNavigationManager<String>(
          onRequestRebuild: () {},
          onEscape: () {},
          onOpenDropdown: () => opened++,
        );
        final scrollController = ScrollController();
        addTearDown(scrollController.dispose);
        final physical = key == LogicalKeyboardKey.space
            ? PhysicalKeyboardKey.space
            : PhysicalKeyboardKey.enter;
        final KeyEvent event = switch (phase) {
          'down' => KeyDownEvent(
            physicalKey: physical,
            logicalKey: key,
            timeStamp: Duration.zero,
          ),
          'repeat' => KeyRepeatEvent(
            physicalKey: physical,
            logicalKey: key,
            timeStamp: Duration.zero,
          ),
          _ => KeyUpEvent(
            physicalKey: physical,
            logicalKey: key,
            timeStamp: Duration.zero,
          ),
        };
        for (final open in [false, true]) {
          for (final input in [
            const TextEditingValue(),
            const TextEditingValue(
              text: 'Apple',
              selection: TextSelection.collapsed(offset: 0),
            ),
            const TextEditingValue(
              text: 'Apple',
              selection: TextSelection.collapsed(offset: 2),
            ),
            const TextEditingValue(
              text: 'Apple',
              selection: TextSelection.collapsed(offset: 5),
            ),
          ]) {
            final before = opened;
            final result = manager.handleKeyEvent(
              event: event,
              filteredItems: [],
              scrollController: scrollController,
              isMounted: () => true,
              isDropdownOpen: open,
              editingValue: input,
            );
            final shouldOpen =
                phase != 'up' &&
                !open &&
                (input.text.isEmpty || input.selection.baseOffset == 0);
            final reason =
                'popup=$open text=${input.text} cursor=${input.selection.baseOffset}';
            expect(opened - before, shouldOpen ? 1 : 0, reason: reason);
            expect(
              result,
              shouldOpen ? KeyEventResult.handled : KeyEventResult.ignored,
              reason: reason,
            );
          }
        }
      });
    }
  }
}
