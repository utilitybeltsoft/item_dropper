import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
];

void main() {
  test('sharing a controller is rejected without detaching its owner', () {
    final controller = ItemDropperController();
    final owner = Object();
    final otherOwner = Object();
    var opens = 0;
    void noOp() {}
    controller.attach(
      owner,
      open: () => opens++,
      close: noOp,
      focus: noOp,
      clear: noOp,
    );
    expect(
      () => controller.attach(
        otherOwner,
        open: noOp,
        close: noOp,
        focus: noOp,
        clear: noOp,
      ),
      throwsStateError,
    );
    controller.detach(otherOwner);
    controller.open();
    expect(opens, 1);
    expect(controller.isAttached, isTrue);
    controller.detach(owner);
    expect(controller.isAttached, isFalse);
    controller.dispose();
  });

  test('commands and attachment do nothing after disposal', () {
    final controller = ItemDropperController();
    controller.open();
    controller.close();
    controller.focus();
    controller.clear();
    expect(controller.isAttached, isFalse);
    controller.dispose();
    controller.dispose();
    expect(controller.open, returnsNormally);
    expect(controller.close, returnsNormally);
    expect(controller.focus, returnsNormally);
    expect(controller.clear, returnsNormally);
    var calls = 0;
    void ignore() => calls++;
    expect(
      () => controller.attach(
        Object(),
        open: ignore,
        close: ignore,
        focus: ignore,
        clear: ignore,
      ),
      returnsNormally,
    );
    controller.open();
    controller.close();
    controller.focus();
    controller.clear();
    expect(calls, 0);
    expect(controller.isAttached, isFalse);
  });

  test(
    'disposal releases handlers even for commands saved before disposal',
    () {
      final calls = <String>[];
      final controller = ItemDropperController();
      controller.attach(
        Object(),
        open: () => calls.add('open'),
        close: () => calls.add('close'),
        focus: () => calls.add('focus'),
        clear: () => calls.add('clear'),
      );
      final commands = [
        controller.open,
        controller.close,
        controller.focus,
        controller.clear,
      ];
      for (final command in commands) {
        command();
      }
      expect(calls, ['open', 'close', 'focus', 'clear']);
      controller.dispose();
      expect(controller.isAttached, isFalse);
      for (final command in commands) {
        command();
      }
      controller.dispose();
      expect(calls, ['open', 'close', 'focus', 'clear']);
    },
  );

  for (final multi in [false, true]) {
    testWidgets(
      'mounting with a disposed controller is harmless: multi=$multi',
      (tester) async {
        final controller = ItemDropperController()..dispose();
        final changes = <ItemDropperItem<String>>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: multi
                  ? MultiItemDropper<String>(
                      items: _items,
                      typingMode: ItemDropperTypingMode.browse,
                      controller: controller,
                      onChanged: changes.addAll,
                      sizing: ItemDropperSizing(width: 300),
                    )
                  : SingleItemDropper<String>(
                      items: _items,
                      typingMode: ItemDropperTypingMode.browse,
                      controller: controller,
                      onChanged: (item) {
                        if (item != null) changes.add(item);
                      },
                      sizing: ItemDropperSizing(width: 300),
                    ),
            ),
          ),
        );
        controller.open();
        controller.clear();
        controller.focus();
        await tester.pumpAndSettle();
        expect(controller.isAttached, isFalse);
        expect(changes, isEmpty);
        expect(find.text('Banana'), findsNothing);
        // Ignoring the disposed controller does not disable ordinary field input.
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Banana'));
        await tester.pumpAndSettle();
        expect(changes, [_items[1]]);
        expect(controller.isAttached, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'late asynchronous commands after disposal are harmless: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        var changes = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: multi
                  ? MultiItemDropper<String>(
                      items: _items,
                      selectedItems: [_items[0]],
                      controller: controller,
                      onChanged: (_) => changes++,
                      sizing: ItemDropperSizing(width: 300),
                    )
                  : SingleItemDropper<String>(
                      items: _items,
                      selectedItem: _items[0],
                      controller: controller,
                      onChanged: (_) => changes++,
                      sizing: ItemDropperSizing(width: 300),
                    ),
            ),
          ),
        );
        final signal = Completer<void>();
        Future<void> callLater() async {
          await signal.future;
          controller.open();
          controller.close();
          controller.focus();
          controller.clear();
        }

        final lateCommands = callLater();
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
        signal.complete();
        await lateCommands;
        await tester.pumpAndSettle();
        expect(controller.isAttached, isFalse);
        expect(changes, 0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'GlobalKey reparenting keeps the controller attached: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        final key = GlobalKey();
        var right = false;
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  final field = multi
                      ? MultiItemDropper<String>(
                          key: key,
                          items: _items,
                          controller: controller,
                          onChanged: (_) {},
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          key: key,
                          items: _items,
                          controller: controller,
                          onChanged: (_) {},
                          sizing: ItemDropperSizing(width: 300),
                        );
                  return Row(
                    children: [
                      right ? const SizedBox(width: 300) : field,
                      right ? field : const SizedBox(width: 300),
                    ],
                  );
                },
              ),
            ),
          ),
        );
        final state = tester.state(find.byKey(key));
        rebuild(() => right = true);
        await tester.pumpAndSettle();
        expect(tester.state(find.byKey(key)), same(state));
        expect(controller.isAttached, isTrue);
        controller.open();
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('follower_300.0')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'replacing an open dropdown removes its popup and reattaches the controller: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        final popup = find.byKey(const ValueKey('follower_300.0'));
        var generation = 0;
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return multi
                      ? MultiItemDropper<String>(
                          typingMode: ItemDropperTypingMode.typing,
                          key: ValueKey(generation),
                          items: _items,
                          controller: controller,
                          onChanged: (_) {},
                          sizing: ItemDropperSizing(width: 300),
                        )
                      : SingleItemDropper<String>(
                          key: ValueKey(generation),
                          items: _items,
                          controller: controller,
                          typingMode: ItemDropperTypingMode.typing,
                          onChanged: (_) {},
                          sizing: ItemDropperSizing(width: 300),
                        );
                },
              ),
            ),
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'App');
        await tester.pumpAndSettle();
        expect(popup, findsOneWidget);

        // Replace just the dropdown while its surrounding Overlay stays mounted.
        rebuild(() => generation++);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(popup, findsNothing);
        expect(controller.isAttached, isTrue);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
        controller.open();
        await tester.pumpAndSettle();
        expect(popup, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'closed clear avoids loading and close cancels remote work: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        var loads = 0;
        final response = Completer<List<ItemDropperItem<String>>>();
        final search = ItemDropperSearch<String>(
          load: (query) {
            loads++;
            return response.future;
          },
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: multi
                  ? MultiItemDropper<String>(
                      items: _items,
                      controller: controller,
                      search: search,
                      selectedItems: [_items.first],
                      onChanged: (_) {},
                      sizing: ItemDropperSizing(width: 300),
                    )
                  : SingleItemDropper<String>(
                      items: _items,
                      controller: controller,
                      search: search,
                      selectedItem: _items.first,
                      onChanged: (_) {},
                      sizing: ItemDropperSizing(width: 300),
                    ),
            ),
          ),
        );
        controller.clear();
        await tester.pump(const Duration(seconds: 1));
        expect(loads, 0);
        controller.open();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(loads, 1);
        expect(find.text('Loading…'), findsOneWidget);
        controller.close();
        await tester.pump();
        response.complete(_items);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('follower_300.0')), findsNothing);
        expect(loads, 1);
      },
    );

    testWidgets('commands, search observation and lifecycle: multi=$multi', (
      tester,
    ) async {
      final popup = find.byKey(const ValueKey('follower_300.0'));
      final original = ItemDropperController();
      final replacement = ItemDropperController();
      addTearDown(original.dispose);
      addTearDown(replacement.dispose);
      var controller = original;
      var enabled = true;
      var selection = [_items.first];
      var changes = 0;
      final queries = <String>[];
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return multi
                    ? MultiItemDropper<String>(
                        typingMode: ItemDropperTypingMode.typing,
                        items: _items,
                        controller: controller,
                        enabled: enabled,
                        selectedItems: selection,
                        onSearchChanged: queries.add,
                        onChanged: (value) => setState(() {
                          selection = value;
                          changes++;
                        }),
                        sizing: ItemDropperSizing(width: 300),
                      )
                    : SingleItemDropper<String>(
                        items: _items,
                        controller: controller,
                        enabled: enabled,
                        typingMode: ItemDropperTypingMode.typing,
                        selectedItem: selection.firstOrNull,
                        onSearchChanged: queries.add,
                        onChanged: (value) => setState(() {
                          selection = value == null ? [] : [value];
                          changes++;
                        }),
                        sizing: ItemDropperSizing(width: 300),
                      );
              },
            ),
          ),
        ),
      );
      expect(original.isAttached, isTrue);
      original.open();
      await tester.pumpAndSettle();
      expect(popup, findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );
      original.clear();
      await tester.pumpAndSettle();
      expect(selection, isEmpty);
      expect(changes, 1);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(queries, isEmpty);
      await tester.enterText(find.byType(TextField), ' ban ');
      await tester.pumpAndSettle();
      expect(queries, [' ban ']);
      original.clear();
      await tester.pumpAndSettle();
      expect(changes, 1);
      expect(queries, [' ban ']);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      original.close();
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isFalse,
      );
      original.focus();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );
      rebuild(() {
        enabled = false;
        selection = [_items.last];
      });
      await tester.pumpAndSettle();
      original.open();
      original.focus();
      original.clear();
      original.close();
      await tester.pumpAndSettle();
      expect(selection, [_items.last]);
      expect(changes, 1);
      expect(popup, findsNothing);
      rebuild(() => controller = replacement);
      await tester.pumpAndSettle();
      expect(original.isAttached, isFalse);
      expect(replacement.isAttached, isTrue);
      rebuild(() => enabled = true);
      await tester.pumpAndSettle();
      original.open();
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      replacement.open();
      await tester.pumpAndSettle();
      expect(popup, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(replacement.isAttached, isFalse);
      replacement.open();
      replacement.clear();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: multi
                ? MultiItemDropper<String>(
                    typingMode: ItemDropperTypingMode.typing,
                    items: _items,
                    controller: replacement,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 300),
                  )
                : SingleItemDropper<String>(
                    items: _items,
                    controller: replacement,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 300),
                  ),
          ),
        ),
      );
      expect(replacement.isAttached, isTrue);
      replacement.open();
      await tester.pumpAndSettle();
      expect(popup, findsOneWidget);
      replacement.dispose();
      expect(replacement.isAttached, isFalse);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  }
}
