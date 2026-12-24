import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_constants.dart';

const _row = ItemDropperItem(value: 'row', label: 'Row');
final _popup = find
    .descendant(
      of: find.byType(CompositedTransformFollower),
      matching: find.byType(Material),
    )
    .first;

void main() {
  for (final multi in [false, true]) {
    for (final above in [false, true]) {
      for (final content in [
        'list',
        'long list',
        'empty',
        'loading',
        'error',
        'max',
      ]) {
        if (content == 'max' && !multi) continue;
        testWidgets(
          'popup attaches to field: multi=$multi above=$above $content',
          (tester) async {
            final controller = ItemDropperController();
            addTearDown(controller.dispose);
            // A caller-supplied input key must still anchor the full popup.
            final inputKey = content == 'empty' ? GlobalKey() : null;
            final pending = Completer<List<ItemDropperItem<String>>>();
            final search = switch (content) {
              'loading' => ItemDropperSearch<String>(
                debounce: Duration.zero,
                load: (_) => pending.future,
              ),
              'error' => ItemDropperSearch<String>(
                debounce: Duration.zero,
                load: (_) async => throw StateError('offline'),
              ),
              _ => null,
            };
            var selections = 0;
            final items = switch (content) {
              'empty' => <ItemDropperItem<String>>[],
              'long list' => List.generate(
                20,
                (i) => ItemDropperItem(value: 'row$i', label: 'Row $i'),
              ),
              _ => [_row],
            };
            final dropdown = multi
                ? MultiItemDropper<String>(
                    items: items,
                    inputKey: inputKey,
                    selectedItems: content == 'max' ? [_row] : null,
                    maxSelected: content == 'max' ? 1 : null,
                    controller: controller,
                    search: search,
                    onChanged: (_) => selections++,
                    sizing: ItemDropperSizing(
                      width: 300,
                      itemHeight: 40,
                      maxDropdownHeight: 200,
                    ),
                  )
                : SingleItemDropper<String>(
                    items: items,
                    inputKey: inputKey,
                    controller: controller,
                    search: search,
                    onChanged: (_) => selections++,
                    sizing: ItemDropperSizing(
                      width: 300,
                      itemHeight: 40,
                      maxDropdownHeight: 200,
                    ),
                  );
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Stack(
                    children: [
                      Positioned(
                        left: 100,
                        top: above ? 540 : 80,
                        child: dropdown,
                      ),
                    ],
                  ),
                ),
              ),
            );
            controller.open();
            await tester.pumpAndSettle();
            final field = tester.getRect(
              find
                  .descendant(
                    of: find.byType(
                      multi
                          ? MultiItemDropper<String>
                          : SingleItemDropper<String>,
                    ),
                    matching: find.byType(CompositedTransformTarget),
                  )
                  .first,
            );
            final popup = tester.getRect(_popup);
            expect(popup.width, field.width);
            if (content == 'empty') {
              final message = find.text(
                ItemDropperLocalizations.english.noResultsFound,
              );
              expect(popup.height, tester.getSize(message).height + 32);
            }
            expect(popup.height, greaterThan(0));
            expect(popup.height, content == 'long list' ? 200 : lessThan(200));
            if (above) {
              expect(
                popup.bottom,
                closeTo(field.top - ItemDropperConstants.kDropdownMargin, 0.01),
              );
            } else {
              expect(
                popup.top,
                closeTo(
                  field.bottom + ItemDropperConstants.kDropdownMargin,
                  0.01,
                ),
              );
            }
            if (content == 'list') {
              await tester.tap(find.text('Row'));
              await tester.pumpAndSettle();
              expect(selections, 1);
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
