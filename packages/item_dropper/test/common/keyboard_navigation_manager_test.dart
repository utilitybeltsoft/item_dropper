import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

class _TrackingScrollController extends ScrollController {
  int clientChecks = 0;

  @override
  bool get hasClients {
    clientChecks++;
    return false;
  }
}

void main() {
  test('hover changes notify only the rows that change', () {
    final manager = KeyboardNavigationManager<int>(
      onRequestRebuild: () {},
      onEscape: () {},
    );
    addTearDown(manager.dispose);
    var firstChanges = 0;
    var secondChanges = 0;
    var thirdChanges = 0;
    manager.hoverListenable(0).addListener(() => firstChanges++);
    manager.hoverListenable(1).addListener(() => secondChanges++);
    manager.hoverListenable(2).addListener(() => thirdChanges++);

    manager.hoverIndex = 0;
    expect([firstChanges, secondChanges, thirdChanges], [1, 0, 0]);
    manager.hoverIndex = 1;
    expect([firstChanges, secondChanges, thirdChanges], [2, 1, 0]);
  });

  testWidgets('hover cleanup uses the current build frame', (tester) async {
    final manager = KeyboardNavigationManager<int>(
      onRequestRebuild: () {},
      onEscape: () {},
    );
    addTearDown(manager.dispose);
    manager.hoverIndex = 1;
    final hovered = manager.hoverListenable(1);

    Future<void> buildRows(Set<int> indices) async {
      await tester.pumpWidget(
        Builder(
          builder: (_) {
            manager.retainHoverRows(indices);
            // Listeners must remain usable until the old rows unmount.
            expect(manager.hoverListenable(1), same(hovered));
            return const SizedBox.shrink();
          },
        ),
      );
      expect(tester.binding.hasScheduledFrame, isFalse);
    }

    await buildRows({0, 1});
    await buildRows({0, 1});
    expect(manager.hoverIndex, 1);
    await buildRows({0});
    expect(manager.hoverIndex, -1);
    expect(manager.hoverListenable(1), isNot(same(hovered)));
  });

  testWidgets('retaining a row again cancels its pending cleanup', (
    tester,
  ) async {
    final manager = KeyboardNavigationManager<int>(
      onRequestRebuild: () {},
      onEscape: () {},
    );
    addTearDown(manager.dispose);
    await tester.pumpWidget(const SizedBox.shrink());
    manager.hoverIndex = 1;
    final hovered = manager.hoverListenable(1);
    manager.retainHoverRows({0, 1});
    expect(tester.binding.hasScheduledFrame, isFalse);

    manager.retainHoverRows({0});
    manager.retainHoverRows({0, 1});
    await tester.pump();
    expect(manager.hoverIndex, 1);
    expect(manager.hoverListenable(1), same(hovered));
  });

  testWidgets('prunes hover notifiers for rows no longer visible', (
    tester,
  ) async {
    final manager = KeyboardNavigationManager<int>(
      onRequestRebuild: () {},
      onEscape: () {},
    );
    addTearDown(manager.dispose);
    await tester.pumpWidget(const SizedBox.shrink());
    final removed = manager.hoverListenable(0);
    final retained = manager.hoverListenable(1);

    manager.retainHoverRows({1});
    await tester.pump();

    expect(identical(removed, manager.hoverListenable(0)), isFalse);
    expect(identical(retained, manager.hoverListenable(1)), isTrue);
  });

  for (final key in [
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowUp,
  ]) {
    for (final disposeBeforeFrame in [false, true]) {
      testWidgets(
        '${key.keyLabel} checks live mounted state: disposed=$disposeBeforeFrame',
        (tester) async {
          late BuildContext ownerContext;
          await tester.pumpWidget(
            Builder(
              builder: (context) {
                ownerContext = context;
                return const SizedBox.shrink();
              },
            ),
          );
          final controller = _TrackingScrollController();
          addTearDown(controller.dispose);
          var mountedChecks = 0;
          final manager = KeyboardNavigationManager<int>(
            onRequestRebuild: tester.binding.scheduleFrame,
            onEscape: () {},
          );
          manager.handleKeyEvent(
            event: KeyDownEvent(
              physicalKey: key == LogicalKeyboardKey.arrowDown
                  ? PhysicalKeyboardKey.arrowDown
                  : PhysicalKeyboardKey.arrowUp,
              logicalKey: key,
              timeStamp: Duration.zero,
            ),
            filteredItems: const [
              ItemDropperItem<int>(value: 1, label: 'One'),
              ItemDropperItem<int>(value: 2, label: 'Two'),
            ],
            scrollController: controller,
            isMounted: () {
              mountedChecks++;
              return ownerContext.mounted;
            },
            isDropdownOpen: true,
          );
          expect(mountedChecks, 0);
          expect(controller.clientChecks, 0);
          if (disposeBeforeFrame) {
            await tester.pumpWidget(const SizedBox.shrink());
          } else {
            await tester.pump();
          }
          expect(ownerContext.mounted, !disposeBeforeFrame);
          expect(mountedChecks, 1);
          expect(controller.clientChecks, disposeBeforeFrame ? 0 : 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
