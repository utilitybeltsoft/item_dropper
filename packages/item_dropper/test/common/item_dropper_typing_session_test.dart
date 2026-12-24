import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/item_dropper_typing_mode.dart';
import 'package:item_dropper/src/common/item_dropper_typing_session.dart';

void main() {
  for (final endSession in [
    'close',
    'options',
    'disable',
    'dispose',
    'route',
  ]) {
    testWidgets('pending activation cannot outlive $endSession', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox.shrink());
      var mode = ItemDropperTypingMode.searchButton;
      var enabled = true;
      var canOpen = true;
      var activations = 0;
      var dismissals = 0;
      final session = ItemDropperTypingSession(
        isAlive: () => true,
        isEnabled: () => enabled,
        canOpenPopup: () => canOpen && enabled,
        typingMode: () => mode,
        rebuild: (update) => update(),
        onActivate: () => activations++,
        onDismiss: () => dismissals++,
      );
      addTearDown(session.dispose);
      session.activateSearch();
      switch (endSession) {
        case 'close':
          session.reset();
        case 'options':
          mode = ItemDropperTypingMode.browse;
          session.typingOptionsChanged();
        case 'disable':
          enabled = false;
          session.disableAfterFrame();
        case 'dispose':
          session.dispose();
        case 'route':
          canOpen = false;
      }
      tester.binding.scheduleFrame();
      await tester.pump();
      expect(activations, 0);
      expect(
        dismissals,
        endSession == 'options' || endSession == 'disable' ? 1 : 0,
      );
    });
  }

  testWidgets('only the latest activation requests focus after layout', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    var activations = 0;
    final session = ItemDropperTypingSession(
      isAlive: () => true,
      isEnabled: () => true,
      canOpenPopup: () => true,
      typingMode: () => ItemDropperTypingMode.searchButton,
      rebuild: (update) => update(),
      onActivate: () => activations++,
      onDismiss: () {},
    );
    addTearDown(session.dispose);
    session.activateSearch();
    session.reset();
    session.activateSearch();
    expect(activations, 0);
    tester.binding.scheduleFrame();
    await tester.pump();
    expect(activations, 1);
    expect(session.searchActivated, isTrue);
    expect(session.typingEnabled, isTrue);
  });

  testWidgets('switching to immediate typing preserves the search text', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    var mode = ItemDropperTypingMode.searchButton;
    var resets = 0;
    var dismissals = 0;
    final session = ItemDropperTypingSession(
      isAlive: () => true,
      isEnabled: () => true,
      canOpenPopup: () => true,
      typingMode: () => mode,
      rebuild: (update) => update(),
      onActivate: () {},
      onDismiss: () => dismissals++,
      onResetSearch: () => resets++,
    );
    addTearDown(session.dispose);
    session.activateSearch();
    tester.binding.scheduleFrame();
    await tester.pump();
    mode = ItemDropperTypingMode.typing;
    session.typingOptionsChanged();
    tester.binding.scheduleFrame();
    await tester.pump();
    expect(session.searchActivated, isFalse);
    expect(session.typingEnabled, isTrue);
    expect(resets, 0);
    expect(dismissals, 0);
  });
}
