import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:material_ui/material_ui.dart';

const apple = ItemDropperItem(value: 'a', label: 'Apple');
const banana = ItemDropperItem(value: 'b', label: 'Banana');
const delay = Duration(milliseconds: 250);

void main() {
  final field = find.byType(TextField);
  late Completer<List<ItemDropperItem<String>>> response;
  late List<ItemDropperItem<String>?> changes;
  late List<String> queries;
  late ItemDropperSearch<String> search;

  Widget demo({
    ItemDropperItem<String>? selected = apple,
    bool enabled = true,
    ItemDropperController? controller,
  }) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SingleItemDropper<String>(
          items: const [ItemDropperItem(value: 'seed', label: 'Banana')],
          controller: controller,
          search: search,
          enabled: enabled,
          selectedItem: selected,
          isSelectionControlled: true,
          typingMode: ItemDropperTypingMode.typing,
          onChanged: changes.add,
          sizing: ItemDropperSizing(width: 300),
        ),
      ),
    ),
  );

  String text(WidgetTester tester) =>
      tester.widget<TextField>(field).controller!.text;

  Future<void> typeDraft(
    WidgetTester tester,
    String draft, {
    ItemDropperController? controller,
    ItemDropperItem<String>? selected = apple,
  }) async {
    response = Completer();
    changes = [];
    queries = [];
    search = ItemDropperSearch<String>(
      debounce: delay,
      load: (query) {
        queries.add(query);
        return response.future;
      },
    );
    await tester.pumpWidget(demo(controller: controller, selected: selected));
    await tester.enterText(field, draft);
  }

  Future<void> blur(WidgetTester tester) async {
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
  }

  for (final debouncing in [true, false]) {
    final stage = debouncing ? 'debounce' : 'loading';
    testWidgets('blur during $stage waits for the matching remote label', (
      tester,
    ) async {
      final selected = debouncing ? null : apple;
      await typeDraft(tester, ' banana ', selected: selected);
      if (debouncing) {
        await blur(tester);
        expect(queries, isEmpty);
        await tester.pump(delay);
      } else {
        await tester.pump(delay);
        tester.widget<TextField>(field).focusNode!.unfocus();
      }
      await tester.pumpAndSettle();
      // Rebuilding with the same controlled selection must keep the draft.
      await tester.pumpWidget(demo(selected: selected));
      expect(queries, ['banana']);
      expect(text(tester), ' banana ');
      expect(changes, isEmpty);
      expect(find.text('Loading…'), findsNothing);

      response.complete([banana]);
      await tester.pumpAndSettle();

      expect(changes, [banana]);
      expect(text(tester), 'Banana');
      expect(queries, ['banana']);
      expect(find.byType(CompositedTransformFollower), findsNothing);
    });
  }

  for (final failed in [false, true]) {
    final outcome = failed ? 'failed' : 'empty';
    testWidgets('a $outcome response restores the previous selection', (
      tester,
    ) async {
      await typeDraft(tester, 'Banana');
      await tester.pump(delay);
      await blur(tester);
      expect(text(tester), 'Banana');

      if (failed) {
        response.completeError(StateError('offline'));
      } else {
        response.complete([]);
      }
      await tester.pumpAndSettle();
      expect(text(tester), 'Apple');
      expect(changes, isEmpty);
    });
  }

  for (final draft in ['   ', ' apple ']) {
    testWidgets('blur resolves "$draft" without a remote lookup', (
      tester,
    ) async {
      await typeDraft(tester, draft);
      await blur(tester);
      await tester.pump(delay);
      final cleared = draft.trim().isEmpty;
      expect(text(tester), cleared ? '' : 'Apple');
      expect(changes, [if (cleared) null]);
      expect(queries, isEmpty);
    });
  }

  testWidgets('a pending blur cannot commit over a new edit', (tester) async {
    await typeDraft(tester, 'Banana');
    await tester.pump(delay);
    await blur(tester);
    await tester.enterText(field, 'Cherry');
    response.complete([banana]);
    await tester.pump();
    expect(text(tester), 'Cherry');
    expect(changes, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final action in ['Escape', 'controller.close', 'controller.clear']) {
    testWidgets('$action cancels the pending draft', (tester) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await typeDraft(tester, 'Banana', controller: controller);
      await tester.pump(delay);
      final clear = action == 'controller.clear';
      if (action == 'Escape') {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      } else {
        await blur(tester);
        if (clear) {
          controller.clear();
        } else {
          controller.close();
        }
      }
      await tester.pumpAndSettle();
      expect(text(tester), clear ? '' : 'Apple');
      response.complete([banana]);
      await tester.pumpAndSettle();
      expect(changes, [if (clear) null]);
      expect(text(tester), clear ? '' : 'Apple');
      expect(queries, ['Banana']);
    });
  }

  for (final action in ['parent selection', 'source change', 'disable']) {
    testWidgets('pending blur validation stops on $action', (tester) async {
      await typeDraft(tester, 'Banana');
      await tester.pump(delay);
      await blur(tester);
      if (action == 'source change') {
        search = ItemDropperSearch(load: (_) async => [banana]);
      }
      final selected = action == 'parent selection' ? null : apple;
      await tester.pumpWidget(
        demo(selected: selected, enabled: action != 'disable'),
      );
      response.complete([banana]);
      await tester.pumpAndSettle();

      expect(text(tester), selected?.label ?? '');
      expect(changes, isEmpty);
    });
  }
}
