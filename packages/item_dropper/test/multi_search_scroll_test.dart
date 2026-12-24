import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

final _rows = List.generate(
  100,
  (index) => ItemDropperItem(value: index, label: 'Row $index'),
);
final _list = find.descendant(
  of: find.byType(CompositedTransformFollower),
  matching: find.byType(ListView),
);

Future<void> _navigate(WidgetTester tester) async {
  for (var i = 0; i < 9; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final kind in ['default', 'custom predicate', 'retained headers']) {
    testWidgets(
      'new results reset immediately without overriding navigation: $kind',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        final search = switch (kind) {
          'custom predicate' => ItemDropperSearch<int>(
            filter: (item, query) => query == 'odd' ? item.value.isOdd : true,
          ),
          'retained headers' => const ItemDropperSearch<int>(
            retainGroupHeaders: true,
          ),
          _ => null,
        };
        final List<ItemDropperRow<int>> items = [
          if (kind == 'retained headers')
            const ItemDropperGroupHeader(label: 'Results'),
          ..._rows,
        ];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MultiItemDropper<int>(
                items: items,
                controller: controller,
                typingMode: ItemDropperTypingMode.typing,
                search: search,
                onChanged: (_) {},
                sizing: ItemDropperSizing(
                  width: 400,
                  maxDropdownHeight: 128,
                  itemHeight: 32,
                ),
              ),
            ),
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        final scroll = tester.widget<ListView>(_list).controller!;
        scroll.jumpTo(400);
        await tester.pump();
        await tester.enterText(
          find.byType(TextField),
          kind == 'custom predicate' ? 'odd' : 'Row',
        );
        expect(scroll.offset, 0);
        expect(scroll.position.isScrollingNotifier.value, isFalse);
        await tester.pump();
        await _navigate(tester);
        expect(scroll.offset, greaterThan(0));
        final navigated = scroll.offset;
        final input = tester.widget<TextField>(find.byType(TextField));
        input.controller!.selection = const TextSelection.collapsed(offset: 0);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(scroll.offset, closeTo(navigated, 0.01));
        controller.clear();
        await tester.pumpAndSettle();
        expect(scroll.offset, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('selection and field clear start results at the top', (
    tester,
  ) async {
    final controller = ItemDropperController();
    addTearDown(controller.dispose);
    var selected = <ItemDropperItem<int>>[];
    final searches = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MultiItemDropper<int>(
            typingMode: ItemDropperTypingMode.typing,
            items: _rows,
            controller: controller,
            onChanged: (items) => selected = List.of(items),
            onSearchChanged: searches.add,
            sizing: ItemDropperSizing(
              width: 400,
              itemHeight: 32,
              maxDropdownHeight: 128,
            ),
          ),
        ),
      ),
    );
    controller.open();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Row');
    await tester.pumpAndSettle();
    await _navigate(tester);
    final scroll = tester.widget<ListView>(_list).controller!;
    expect(scroll.offset, greaterThan(0));
    await tester.tap(find.descendant(of: _list, matching: find.text('Row 8')));
    await tester.pumpAndSettle();
    expect(selected, hasLength(1));
    expect(scroll.offset, 0);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    await tester.enterText(find.byType(TextField), 'Row');
    await tester.pumpAndSettle();
    await _navigate(tester);
    expect(scroll.offset, greaterThan(0));
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
    expect(selected, hasLength(1)); // First clear only clears the query.
    expect(searches, ['Row', 'Row']); // Programmatic clears are silent.
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'remote results start at zero after queries change while loading',
    (tester) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      final waiting = Completer<List<ItemDropperItem<int>>>();
      final ready = Completer<List<ItemDropperItem<int>>>();
      final search = ItemDropperSearch<int>(
        debounce: Duration.zero,
        load: (query) => switch (query) {
          'waiting' => waiting.future,
          'ready' => ready.future,
          _ => Future.value(_rows),
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiItemDropper<int>(
              key: const PageStorageKey('remote'),
              items: const [],
              controller: controller,
              typingMode: ItemDropperTypingMode.typing,
              search: search,
              onChanged: (_) {},
              sizing: ItemDropperSizing(
                width: 400,
                itemHeight: 32,
                maxDropdownHeight: 128,
              ),
            ),
          ),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      final scroll = tester.widget<ListView>(_list).controller!;
      scroll.jumpTo(400);
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'waiting');
      expect(scroll.offset, 0);
      await tester.pump();
      expect(scroll.hasClients, isFalse);
      await tester.enterText(find.byType(TextField), 'ready');
      await tester.pump();
      ready.complete(_rows);
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      await _navigate(tester);
      final navigated = scroll.offset;
      expect(navigated, greaterThan(0));
      waiting.complete(_rows.reversed.toList());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(scroll.offset, closeTo(navigated, 0.01));
      expect(tester.takeException(), isNull);
    },
  );
}
