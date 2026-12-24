import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _a = ItemDropperItem(value: 'a', label: 'Alpha');
const _b = ItemDropperItem(value: 'b', label: 'Beta');
const _header = ItemDropperGroupHeader(label: 'Group');

class _Remote {
  final queries = <String>[];
  Completer<List<ItemDropperRow<String>>>? pending;
  Future<List<ItemDropperRow<String>>> load(String query) {
    queries.add(query);
    return pending?.future ?? Future.value([_header, _a, _b]);
  }
}

Widget _editor(
  bool multi,
  ItemDropperSearch<String>? search,
  ItemDropperController controller, {
  List<ItemDropperItem<String>> selected = const [],
  ValueChanged<List<ItemDropperItem<String>>>? onChanged,
}) => multi
    ? MultiItemDropper<String>(
        items: const [_b],
        selectedItems: selected,
        typingMode: ItemDropperTypingMode.typing,
        search: search,
        controller: controller,
        onChanged: onChanged ?? (_) {},
        sizing: ItemDropperSizing(width: 350),
      )
    : SingleItemDropper<String>(
        items: const [_b],
        selectedItem: selected.firstOrNull,
        typingMode: ItemDropperTypingMode.typing,
        search: search,
        controller: controller,
        onChanged: (item) => onChanged?.call([?item]),
        sizing: ItemDropperSizing(width: 350),
      );

void main() {
  for (final multi in [false, true]) {
    for (final keyedClosure in [false, true]) {
      testWidgets(
        'inline policy preserves completed data and selection rebuilds: multi=$multi keyed=$keyedClosure',
        (tester) async {
          final remote = _Remote();
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          late StateSetter rebuild;
          var selected = <ItemDropperItem<String>>[];
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (_, setState) {
                    rebuild = setState;
                    // A new policy on every build, using either equal method tear-offs or
                    // fresh closures explicitly declaring the same remote source.
                    return _editor(
                      multi,
                      ItemDropperSearch<String>(
                        load: keyedClosure
                            ? (query) => remote.load(query)
                            : remote.load,
                        sourceKey: keyedClosure ? 'catalog' : null,
                        debounce: Duration.zero,
                      ),
                      controller,
                      selected: selected,
                      onChanged: (value) => setState(() => selected = value),
                    );
                  },
                ),
              ),
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          expect(remote.queries, ['']);
          for (var i = 0; i < 3; i++) {
            rebuild(() {});
            await tester.pumpAndSettle();
            expect(remote.queries, ['']);
            expect(find.text('Alpha'), findsOneWidget);
            expect(find.text('Loading…'), findsNothing);
          }
          await tester.tap(find.text('Alpha'));
          await tester.pumpAndSettle();
          expect(selected, [_a]);
          expect(remote.queries, ['']);
          rebuild(() {});
          await tester.pumpAndSettle();
          expect(remote.queries, ['']);
        },
      );

      testWidgets(
        'inline policy preserves an in-flight request: multi=$multi keyed=$keyedClosure',
        (tester) async {
          final remote = _Remote()
            ..pending = Completer<List<ItemDropperRow<String>>>();
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          late StateSetter rebuild;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (_, setState) {
                    rebuild = setState;
                    return _editor(
                      multi,
                      ItemDropperSearch<String>(
                        load: keyedClosure
                            ? (query) => remote.load(query)
                            : remote.load,
                        sourceKey: keyedClosure ? 'catalog' : null,
                        debounce: Duration.zero,
                      ),
                      controller,
                    );
                  },
                ),
              ),
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          for (var i = 0; i < 3; i++) {
            rebuild(() {});
            await tester.pumpAndSettle();
          }
          expect(remote.queries, ['']);
          remote.pending!.complete([_a]);
          await tester.pumpAndSettle();
          expect(find.text('Alpha'), findsOneWidget);
          expect(find.text('Loading…'), findsNothing);
          expect(remote.queries, ['']);
        },
      );
    }

    testWidgets(
      'source key changes refresh and reject stale completions: multi=$multi',
      (tester) async {
        final first = Completer<List<ItemDropperItem<String>>>();
        final second = Completer<List<ItemDropperItem<String>>>();
        final calls = <String>[];
        var source = 'first';
        late StateSetter rebuild;
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  final current = source;
                  return _editor(
                    multi,
                    ItemDropperSearch<String>(
                      sourceKey: current,
                      debounce: Duration.zero,
                      load: (_) {
                        calls.add(current);
                        return current == 'first'
                            ? first.future
                            : second.future;
                      },
                    ),
                    controller,
                  );
                },
              ),
            ),
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        rebuild(() => source = 'second');
        await tester.pumpAndSettle();
        expect(calls, ['first', 'second']);
        second.complete([_b]);
        await tester.pumpAndSettle();
        first.complete([_a]);
        await tester.pumpAndSettle();
        expect(find.text('Beta'), findsOneWidget);
        expect(find.text('Alpha'), findsNothing);
        expect(calls, ['first', 'second']);
      },
    );

    testWidgets('local policy changes apply without refetching: multi=$multi', (
      tester,
    ) async {
      final remote = _Remote();
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      late StateSetter rebuild;
      var filtered = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setState) {
                rebuild = setState;
                return _editor(
                  multi,
                  ItemDropperSearch<String>(
                    load: remote.load,
                    debounce: Duration.zero,
                    retainGroupHeaders: !filtered,
                    highlightMatches: filtered,
                    foldDiacritics: filtered,
                    filter: (item, _) => !filtered || item.value == 'b',
                    compare: (a, b, _) => filtered
                        ? b.label.compareTo(a.label)
                        : a.label.compareTo(b.label),
                  ),
                  controller,
                );
              },
            ),
          ),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'q');
      await tester.pumpAndSettle();
      expect(remote.queries, ['', 'q']);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Group'), findsOneWidget);
      rebuild(() => filtered = true);
      await tester.pumpAndSettle();
      expect(remote.queries, ['', 'q']);
      expect(find.text('Alpha'), findsNothing);
      expect(find.text('Group'), findsNothing);
      expect(find.text('Beta'), findsOneWidget);
    });

    testWidgets(
      'removing and restoring remote load changes sources: multi=$multi',
      (tester) async {
        final remote = _Remote();
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        late StateSetter rebuild;
        var remoteEnabled = true;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  return _editor(
                    multi,
                    ItemDropperSearch<String>(
                      load: remoteEnabled ? remote.load : null,
                      debounce: Duration.zero,
                    ),
                    controller,
                  );
                },
              ),
            ),
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        expect(find.text('Alpha'), findsOneWidget);
        rebuild(() => remoteEnabled = false);
        await tester.pumpAndSettle();
        expect(find.text('Alpha'), findsNothing);
        expect(find.text('Beta'), findsOneWidget);
        rebuild(() => remoteEnabled = true);
        await tester.pumpAndSettle();
        expect(find.text('Alpha'), findsOneWidget);
        expect(remote.queries, ['', '']);
      },
    );
  }
}
