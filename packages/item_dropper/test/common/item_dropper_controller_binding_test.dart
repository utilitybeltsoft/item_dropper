import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_controller_binding.dart';

void main() {
  testWidgets(
    'binding routes commands, replaces controllers and releases ownership',
    (tester) async {
      final calls = <String>[];
      final binding = ItemDropperControllerBinding(
        isMounted: () => true,
        open: () => calls.add('open'),
        close: () => calls.add('close'),
        focus: () => calls.add('focus'),
        clear: () => calls.add('clear'),
      );
      final first = ItemDropperController();
      final second = ItemDropperController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      addTearDown(binding.dispose);
      binding.update(first);
      first.open();
      first.focus();
      first.clear();
      first.close();
      expect(calls, ['open', 'focus', 'clear', 'close']);
      binding.update(second);
      expect(first.isAttached, isFalse);
      first.open();
      expect(calls, hasLength(4));
      second.open();
      binding.deactivate();
      expect(second.isAttached, isFalse);
      binding.update(second);
      expect(second.isAttached, isTrue);
      binding.dispose();
      expect(second.isAttached, isFalse);
      second.open();
      expect(calls, hasLength(5));
    },
  );

  for (final cancellation in ['deactivate', 'dispose', 'replace', 'unmount']) {
    testWidgets('pending controller handoff is cancelled by $cancellation', (
      tester,
    ) async {
      var mounted = true;
      final controller = ItemDropperController();
      final replacement = ItemDropperController();
      final owner = Object();
      void ignore() {}
      controller.attach(
        owner,
        open: ignore,
        close: ignore,
        focus: ignore,
        clear: ignore,
      );
      final binding = ItemDropperControllerBinding(
        isMounted: () => mounted,
        open: ignore,
        close: ignore,
        focus: ignore,
        clear: ignore,
      );
      addTearDown(controller.dispose);
      addTearDown(replacement.dispose);
      addTearDown(binding.dispose);
      binding.update(controller);
      switch (cancellation) {
        case 'deactivate':
          binding.deactivate();
        case 'dispose':
          binding.dispose();
        case 'replace':
          binding.update(replacement);
        case 'unmount':
          mounted = false;
      }
      controller.detach(owner);
      await tester.pump();
      expect(controller.isAttached, isFalse);
      expect(replacement.isAttached, cancellation == 'replace');
    });
  }

  testWidgets('pending handoff is ignored after controller disposal', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    final controller = ItemDropperController();
    var calls = 0;
    void handler() => calls++;
    controller.attach(
      Object(),
      open: handler,
      close: handler,
      focus: handler,
      clear: handler,
    );
    final binding = ItemDropperControllerBinding(
      isMounted: () => true,
      open: handler,
      close: handler,
      focus: handler,
      clear: handler,
    );
    addTearDown(binding.dispose);
    binding.update(controller);
    controller.dispose();
    // Attachment was scheduled while the previous owner was still attached.
    tester.binding.scheduleFrame();
    await tester.pump();
    controller.open();
    controller.close();
    controller.focus();
    controller.clear();
    expect(controller.isAttached, isFalse);
    expect(calls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending handoff attaches after previous owner detaches', (
    tester,
  ) async {
    final controller = ItemDropperController();
    final owner = Object();
    var calls = 0;
    void ignore() {}
    controller.attach(
      owner,
      open: ignore,
      close: ignore,
      focus: ignore,
      clear: ignore,
    );
    final binding = ItemDropperControllerBinding(
      isMounted: () => true,
      open: () => calls++,
      close: ignore,
      focus: ignore,
      clear: ignore,
    );
    addTearDown(controller.dispose);
    addTearDown(binding.dispose);
    binding.update(controller);
    controller.detach(owner);
    await tester.pumpWidget(const SizedBox());
    expect(controller.isAttached, isTrue);
    controller.open();
    expect(calls, 1);
  });
}
