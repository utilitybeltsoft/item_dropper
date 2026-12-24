import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:material_ui/material_ui.dart';

import '../support/native_test_helpers.dart';

void searchWorkflows() {
  testWidgets(
    'accent folding and match controls work in both dialog previews',
    (tester) async {
      await startTester(tester);
      await tap(tester, find.text('Try search features'));
      for (final multi in [false, true]) {
        final dropdown = find.byKey(
          ValueKey(multi ? 'searchMultiPreview' : 'searchSinglePreview'),
        );
        await open(tester, dropdown);
        await type(tester, dropdown, 'cafe');
        expect(row('Café'), findsOneWidget);
        final highlightEnabled = tester
            .widget<SwitchListTile>(
              find.byKey(const ValueKey('searchHighlightMatches')),
            )
            .value;
        expect(
          tester.widget<Text>(row('Café')).textSpan != null,
          highlightEnabled,
        );
        // Change options through the real dialog controls, then search again.
        await tap(tester, find.byKey(const ValueKey('searchHighlightMatches')));
        await open(tester, dropdown);
        await type(tester, dropdown, 'cafe');
        expect(row('Café'), findsOneWidget);
        expect(
          tester.widget<Text>(row('Café')).textSpan != null,
          !highlightEnabled,
        );
        await tap(tester, find.byKey(const ValueKey('searchFoldDiacritics')));
        await open(tester, dropdown);
        await type(tester, dropdown, 'cafe');
        expect(row('Café'), findsNothing);
        await tap(tester, find.byKey(const ValueKey('searchFoldDiacritics')));
        await open(tester, dropdown);
        await type(tester, dropdown, 'cafe');
        await choose(tester, 'Café');
        if (multi) {
          expect(
            tester
                .widget<MultiItemDropper<String>>(dropdown)
                .selectedItems!
                .single
                .value,
            'cafe',
          );
        } else {
          expect(
            tester
                .widget<SingleItemDropper<String>>(dropdown)
                .selectedItem!
                .value,
            'cafe',
          );
        }
        if (popup.evaluate().isNotEmpty) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      }
      await tap(tester, find.widgetWithText(TextButton, 'Close'));
      expect(find.byKey(const ValueKey('searchSinglePreview')), findsNothing);
      expect(popup, findsNothing);
    },
  );

  for (final multi in [false, true]) {
    testWidgets(
      '${multi ? 'multi' : 'single'} remote loading, Retry and stale responses in the native window',
      (tester) async {
        await startTester(tester);
        final queries = <String>[];
        final replies = <Completer<List<ItemDropperRow<String>>>>[];
        Future<List<ItemDropperRow<String>>> load(String query) {
          queries.add(query);
          final reply = Completer<List<ItemDropperRow<String>>>();
          replies.add(reply);
          return reply.future;
        }

        // Only the server transport is controlled here. The actual dropdown,
        // overlay, focus, debouncing, error feedback and Retry button all run in
        // the native app. No internal controllers or test hooks are replaced.
        final search = ItemDropperSearch<String>(load: load);
        ItemDropperItem<String>? selected;
        List<ItemDropperItem<String>> selectedItems = [];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 500,
                  child: StatefulBuilder(
                    builder: (context, setState) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Native remote search scenario'),
                        if (multi)
                          MultiItemDropper<String>(
                            key: const ValueKey('remotePreview'),
                            items: const [
                              ItemDropperItem(
                                value: 'seed',
                                label: 'Local seed',
                              ),
                            ],
                            search: search,
                            selectedItems: selectedItems,
                            isSelectionControlled: true,
                            typingMode: ItemDropperTypingMode.typing,
                            onChanged: (value) =>
                                setState(() => selectedItems = value),
                          )
                        else
                          SingleItemDropper<String>(
                            key: const ValueKey('remotePreview'),
                            items: const [
                              ItemDropperItem(
                                value: 'seed',
                                label: 'Local seed',
                              ),
                            ],
                            search: search,
                            selectedItem: selected,
                            isSelectionControlled: true,
                            typingMode: ItemDropperTypingMode.typing,
                            onChanged: (value) =>
                                setState(() => selected = value),
                          ),
                        Text(
                          'Committed: ${multi ? selectedItems.map((item) => item.label).join(', ') : selected?.label ?? ''}',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final dropdown = find.byKey(const ValueKey('remotePreview'));
        await tester.tap(input(dropdown));
        // Advance the debounce while keeping the loader response pending.
        await tester.pump(const Duration(milliseconds: 350));
        expect(queries, ['']);
        expect(row('Loading…'), findsOneWidget);
        expect(row('Local seed'), findsNothing);
        replies.last.completeError(StateError('offline'));
        await tester.pumpAndSettle();
        expect(row('Search failed. Try again.'), findsOneWidget);
        expect(row('Retry'), findsOneWidget);
        await tester.tap(row('Retry'));
        await tester.pump(const Duration(milliseconds: 350));
        expect(queries, ['', '']);
        expect(row('Loading…'), findsOneWidget);
        replies.last.complete(const [
          ItemDropperItem(value: 'remote', label: 'Remote choice'),
        ]);
        await tester.pumpAndSettle();
        expect(row('Remote choice'), findsOneWidget);
        expect(row('Search failed. Try again.'), findsNothing);

        await tester.enterText(input(dropdown), 'old');
        await tester.pump(const Duration(milliseconds: 350));
        final old = replies.last;
        await tester.enterText(input(dropdown), 'fresh');
        await tester.pump(const Duration(milliseconds: 350));
        expect(queries, ['', '', 'old', 'fresh']);
        replies.last.complete(const [
          ItemDropperItem(value: 'fresh', label: 'Fresh choice'),
        ]);
        await tester.pumpAndSettle();
        expect(row('Fresh choice'), findsOneWidget);
        old.complete(const [
          ItemDropperItem(value: 'old', label: 'Obsolete choice'),
        ]);
        await tester.pumpAndSettle();
        expect(row('Obsolete choice'), findsNothing);
        expect(row('Fresh choice'), findsOneWidget);
        await choose(tester, 'Fresh choice');
        expect(find.text('Committed: Fresh choice'), findsOneWidget);

        await tester.tap(input(dropdown));
        await tester.enterText(input(dropdown), 'late');
        await tester.pump(const Duration(milliseconds: 350));
        expect(queries.last, 'late');
        final late = replies.last;
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(popup, findsNothing);
        late.complete(const [
          ItemDropperItem(value: 'late', label: 'Late choice'),
        ]);
        await tester.pumpAndSettle();
        expect(popup, findsNothing);
        expect(find.text('Committed: Fresh choice'), findsOneWidget);
      },
    );
  }
}
