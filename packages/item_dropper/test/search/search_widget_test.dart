import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const seed = ItemDropperItem(value: 'seed', label: 'Local seed');
const remote = ItemDropperItem(value: 'remote', label: 'Server supplied');
const banana = ItemDropperItem(value: 'b', label: 'Banana', isDeletable: true);
const header = ItemDropperGroupHeader(label: 'Group A');
const alpine = ItemDropperItem(value: 'x2', label: 'Alpine');
const apricot = ItemDropperItem(value: 'x1', label: 'Apricot');

Widget demo(
  bool multi,
  ItemDropperSearch<String> search, {
  List<ItemDropperRow<String>> items = const [seed],
  List<ItemDropperItem<String>> selected = const [],
  ValueChanged<List<ItemDropperItem<String>>>? onChanged,
  ItemDropperLocalizations? localizations,
  bool enabled = true,
  ValueChanged<ItemDropperItem<String>>? onDelete,
}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: multi
          ? MultiItemDropper<String>(
              typingMode: ItemDropperTypingMode.typing,
              items: items,
              enabled: enabled,
              search: search,
              selectedItems: selected,
              onChanged: onChanged ?? (_) {},
              localizations: localizations,
              onDeleteItem: onDelete,
              sizing: ItemDropperSizing(width: 300),
            )
          : SingleItemDropper<String>(
              items: items,
              enabled: enabled,
              search: search,
              typingMode: ItemDropperTypingMode.typing,
              onChanged: (item) => onChanged?.call(item == null ? [] : [item]),
              localizations: localizations,
              onDeleteItem: onDelete,
              sizing: ItemDropperSizing(width: 300),
            ),
    ),
  ),
);

void main() {
  for (final multi in [false, true]) {
    final kind = multi ? 'multi' : 'single';
    testWidgets('$kind skips popup sorting while disabled', (tester) async {
      const items = [apricot, alpine];
      var comparisons = 0;
      final policy = ItemDropperSearch<String>(
        compare: (a, b, _) {
          comparisons++;
          return a.label.compareTo(b.label);
        },
      );
      await tester.pumpWidget(
        demo(multi, policy, items: items, enabled: false),
      );
      await tester.pumpAndSettle();
      expect(comparisons, 0);

      await tester.pumpWidget(demo(multi, policy, items: items));
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(comparisons, greaterThan(0));
      expect(
        tester.getTopLeft(find.text('Alpine')).dy,
        lessThan(tester.getTopLeft(find.text('Apricot')).dy),
      );
    });

    testWidgets(
      '$kind supports custom value matching, ranking, and retained group headers',
      (tester) async {
        const otherHeader = ItemDropperGroupHeader(label: 'Group B');
        const other = ItemDropperItem(value: 'other', label: 'Other');
        final List<ItemDropperRow<String>> items = [
          header,
          alpine,
          apricot,
          otherHeader,
          other,
        ];
        final policy = ItemDropperSearch<String>(
          filter: (item, query) => item.value.startsWith(query),
          compare: (a, b, _) => b.label.compareTo(a.label),
          retainGroupHeaders: true,
        );
        await tester.pumpWidget(demo(multi, policy, items: items));
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'x');
        await tester.pumpAndSettle();
        expect(find.text('Group A'), findsOneWidget);
        expect(find.text('Group B'), findsNothing);
        expect(find.text('Other'), findsNothing);
        expect(
          tester.getTopLeft(find.text('Apricot')).dy,
          lessThan(tester.getTopLeft(find.text('Alpine')).dy),
        );
        // Changing the policy while the popup is open invalidates cached results.
        await tester.pumpWidget(
          demo(
            multi,
            ItemDropperSearch<String>(
              filter: (item, _) => item.value == 'x2',
              retainGroupHeaders: true,
            ),
            items: items,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Alpine'), findsOneWidget);
        expect(find.text('Apricot'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '$kind shows loading and accepts authoritative remote choices outside local items',
      (tester) async {
        final response = Completer<List<ItemDropperItem<String>>>();
        List<ItemDropperItem<String>>? selection;
        final queries = <String>[];
        final policy = ItemDropperSearch<String>(
          debounce: Duration.zero,
          load: (query) {
            queries.add(query);
            return response.future;
          },
        );
        await tester.pumpWidget(
          demo(
            multi,
            policy,
            onChanged: (items) => selection = items,
            localizations: const ItemDropperLocalizations(
              searchLoading: 'Fetching choices',
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(queries, contains(''));
        expect(find.text('Fetching choices'), findsOneWidget);
        response.complete([remote]);
        await tester.pumpAndSettle();
        expect(find.text('Server supplied'), findsOneWidget);
        expect(find.text('Local seed'), findsNothing);
        await tester.tap(find.text('Server supplied').last);
        await tester.pumpAndSettle();
        expect(selection, [remote]);
        if (!multi) {
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'Server supplied',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '$kind rejects out-of-order remote results and preserves current query',
      (tester) async {
        final requests = <String, Completer<List<ItemDropperItem<String>>>>{};
        final policy = ItemDropperSearch<String>(
          debounce: Duration.zero,
          load: (query) => (requests[query] ??= Completer()).future,
        );
        await tester.pumpWidget(demo(multi, policy));
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'old');
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'new');
        await tester.pumpAndSettle();
        requests['new']!.complete([remote]);
        await tester.pumpAndSettle();
        requests['old']!.complete([seed]);
        requests['']!.complete([seed]);
        await tester.pumpAndSettle();
        expect(find.text('Server supplied'), findsOneWidget);
        expect(find.text('Local seed'), findsNothing);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'new',
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('$kind localizes loader failure and retries the active query', (
      tester,
    ) async {
      final errors = <Object>[];
      final selections = <List<ItemDropperItem<String>>>[];
      var attempts = 0;
      final policy = ItemDropperSearch<String>(
        debounce: Duration.zero,
        load: (query) async {
          if (attempts++ == 0) throw StateError('offline');
          return [remote];
        },
        onError: (error, _) => errors.add(error),
      );
      await tester.pumpWidget(
        demo(
          multi,
          policy,
          onChanged: selections.add,
          localizations: const ItemDropperLocalizations(
            searchError: 'Cannot fetch choices',
            retrySearch: 'Try again',
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.text('Cannot fetch choices'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(errors, hasLength(1));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Server supplied'), findsOneWidget);
      expect(find.text('Cannot fetch choices'), findsNothing);
      expect(find.text('Try again'), findsNothing);
      expect(attempts, 2);
      await tester.tap(find.text('Server supplied'));
      await tester.pumpAndSettle();
      expect(selections, [
        [remote],
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '$kind shows an empty remote result instead of stale seed items',
      (tester) async {
        await tester.pumpWidget(
          demo(
            multi,
            ItemDropperSearch<String>(
              debounce: Duration.zero,
              load: (_) async => [],
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(find.text('No results found'), findsOneWidget);
        expect(find.text('Local seed'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('$kind ignores a pending loader error after disabling', (
      tester,
    ) async {
      final response = Completer<List<ItemDropperItem<String>>>();
      final errors = <Object>[];
      final policy = ItemDropperSearch<String>(
        debounce: Duration.zero,
        load: (_) => response.future,
        onError: (error, _) => errors.add(error),
      );
      await tester.pumpWidget(demo(multi, policy));
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.pumpWidget(demo(multi, policy, enabled: false));
      await tester.pumpAndSettle();
      response.completeError(StateError('late failure'));
      await tester.pumpAndSettle();
      expect(errors, isEmpty);
      expect(find.text('Search failed. Try again.'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final dismiss in ['outside', 'arrow', 'escape']) {
      testWidgets(
        '$kind cancels $dismiss dismissal and refreshes when reopened',
        (tester) async {
          final response = Completer<List<ItemDropperItem<String>>>();
          var calls = 0;
          final policy = ItemDropperSearch<String>(
            debounce: Duration.zero,
            load: (_) {
              calls++;
              return response.future;
            },
          );
          await tester.pumpWidget(demo(multi, policy));
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(calls, 1);
          if (dismiss == 'outside') {
            await tester.tapAt(const Offset(5, 5));
          } else if (dismiss == 'arrow') {
            await tester.tap(find.byIcon(Icons.arrow_drop_up));
          } else {
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          }
          await tester.pumpAndSettle();
          response.complete([remote]);
          await tester.pumpAndSettle();
          expect(find.text('Server supplied'), findsNothing);
          expect(find.text('Loading…'), findsNothing);
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(calls, 2);
          expect(find.text('Server supplied'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      '$kind clear button requests the empty query without waiting for old work',
      (tester) async {
        final requests = <String>[];
        final pending = Completer<List<ItemDropperItem<String>>>();
        final policy = ItemDropperSearch<String>(
          debounce: Duration.zero,
          load: (query) {
            requests.add(query);
            return query.isEmpty ? Future.value([remote]) : pending.future;
          },
        );
        await tester.pumpWidget(demo(multi, policy));
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'pending');
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.clear));
        await tester.pumpAndSettle();
        expect(requests, ['', 'pending', '']);
        pending.complete([seed]);
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
        expect(find.text('Local seed'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '$kind removes confirmed remote deletions from the cached results',
      (tester) async {
        final deleted = <ItemDropperItem<String>>[];
        final policy = ItemDropperSearch<String>(
          debounce: Duration.zero,
          load: (_) async => [banana],
        );
        await tester.pumpWidget(demo(multi, policy, onDelete: deleted.add));
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Banana').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(deleted, [banana]);
        expect(find.text('Banana'), findsNothing);
        expect(find.text('No results found'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '$kind does not submit the replacement for a deleted remote row',
      (tester) async {
        final changes = <List<ItemDropperItem<String>>>[];
        final policy = ItemDropperSearch<String>(
          debounce: Duration.zero,
          load: (_) async => [banana, alpine, apricot],
        );
        await tester.pumpWidget(
          demo(multi, policy, onDelete: (_) {}, onChanged: changes.add),
        );
        final field = find.byType(TextField);
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Banana'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Banana'), findsNothing);
        expect(find.text('Alpine'), findsOneWidget);
        expect(find.text('Apricot'), findsOneWidget);

        // Two choices remain, so submitting requires a fresh highlight.
        tester.widget<TextField>(field).onSubmitted!('');
        await tester.pumpAndSettle();
        expect(changes, isEmpty);
      },
    );

    testWidgets('$kind ignores remote completion after disposal', (
      tester,
    ) async {
      final response = Completer<List<ItemDropperItem<String>>>();
      await tester.pumpWidget(
        demo(
          multi,
          ItemDropperSearch<String>(
            debounce: Duration.zero,
            load: (_) => response.future,
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      response.complete([remote]);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'multi excludes selected remote values while retaining their matching group',
    (tester) async {
      await tester.pumpWidget(
        demo(
          true,
          ItemDropperSearch<String>(
            debounce: Duration.zero,
            retainGroupHeaders: true,
            load: (_) async => [header, alpine, apricot],
          ),
          selected: [alpine],
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'query');
      await tester.pumpAndSettle();
      final popup = find.byWidgetPredicate(
        (widget) => widget is Material && widget.elevation == 4,
      );
      expect(
        find.descendant(of: popup, matching: find.text('Alpine')),
        findsNothing,
      );
      expect(
        find.descendant(of: popup, matching: find.text('Group A')),
        findsOneWidget,
      );
      final list = tester.widget<ListView>(
        find.descendant(of: popup, matching: find.byType(ListView)),
      );
      list.controller!.jumpTo(list.controller!.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: popup, matching: find.text('Apricot')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
