import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_search_lifecycle.dart';

void main() {
  testWidgets(
    'changed source refreshes after layout using current focus state',
    (tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      var focused = true;
      var showing = false;
      var enabled = true;
      var opens = 0;
      var rebuilds = 0;
      final lifecycle = ItemDropperSearchLifecycle<String>(
        canInteract: () => enabled,
        isFocused: () => focused,
        isShowing: () => showing,
        clearHighlights: () {},
        show: () => opens++,
        rebuild: () => rebuilds++,
      );
      addTearDown(lifecycle.dispose);
      ItemDropperSearch<String> source(String key) =>
          ItemDropperSearch(sourceKey: key, load: (_) async => []);
      lifecycle.updatePolicy(source('a'));
      expect(opens, 0);
      focused = false; // Closed before the scheduled refresh.
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 1));
      expect(opens, 0);
      showing = true; // An open popup can refresh without text-field focus.
      lifecycle.updatePolicy(source('b'));
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 1));
      expect(opens, 1);
      expect(rebuilds, 1);
      lifecycle.updatePolicy(source('b')); // Same source; no extra refresh.
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 1));
      expect(opens, 1);
      lifecycle.updatePolicy(source('c'));
      enabled = false;
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 1));
      expect(opens, 1);
    },
  );

  testWidgets('source refresh cannot run after disposal', (tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    var callbacks = 0;
    final lifecycle = ItemDropperSearchLifecycle<String>(
      canInteract: () => true,
      isFocused: () => true,
      isShowing: () => true,
      clearHighlights: () => callbacks++,
      show: () => callbacks++,
      rebuild: () => callbacks++,
    );
    lifecycle.updatePolicy(ItemDropperSearch(load: (_) async => []));
    lifecycle.dispose();
    tester.binding.scheduleFrame();
    await tester.pump(const Duration(milliseconds: 1));
    expect(callbacks, 0);
  });

  testWidgets(
    'remote completion publishes current results before showing them',
    (tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      final result = Completer<List<ItemDropperItem<String>>>();
      final events = <String>[];
      late ItemDropperSearchLifecycle<String> lifecycle;
      lifecycle = ItemDropperSearchLifecycle<String>(
        canInteract: () => true,
        isFocused: () => true,
        isShowing: () => true,
        clearHighlights: () => events.add('highlights'),
        show: () {
          events.add(lifecycle.controller.items.single.label);
          events.add('show');
        },
        rebuild: () => events.add('rebuild'),
      );
      addTearDown(lifecycle.dispose);
      lifecycle.controller.request(
        '',
        ItemDropperSearch(load: (_) => result.future, debounce: Duration.zero),
      );
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 1));
      result.complete([const ItemDropperItem(value: 'a', label: 'Apple')]);
      tester.binding.scheduleFrame();
      await tester.pump(const Duration(milliseconds: 1));
      expect(events, ['highlights', 'Apple', 'show', 'rebuild']);
    },
  );

  testWidgets('popup messages prioritize limit, loading, error, then empty', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    final pending = Completer<List<ItemDropperItem<String>>>();
    final lifecycle = ItemDropperSearchLifecycle<String>(
      canInteract: () => true,
      isFocused: () => false,
      isShowing: () => false,
      clearHighlights: () {},
      show: () {},
      rebuild: () {},
    );
    addTearDown(lifecycle.dispose);
    const loc = ItemDropperLocalizations(
      noResultsFound: 'Empty',
      searchLoading: 'Wait',
      searchError: 'Failed',
      maxItemsReachedOverlay: 'Full',
    );
    String? message({bool empty = true, bool limit = false}) => lifecycle
        .popupMessage(localizations: loc, isEmpty: empty, isAtLimit: limit);
    expect(message(empty: false), isNull);
    expect(message(), 'Empty');
    lifecycle.controller.request(
      '',
      ItemDropperSearch(load: (_) => pending.future, debounce: Duration.zero),
    );
    expect(message(), 'Wait');
    expect(message(limit: true), 'Full');
    tester.binding.scheduleFrame();
    await tester.pump(const Duration(milliseconds: 1));
    pending.completeError(StateError('offline'));
    tester.binding.scheduleFrame();
    await tester.pump(const Duration(milliseconds: 1));
    expect(message(empty: false), 'Failed');
    expect(message(limit: true), 'Full');
    lifecycle.controller.reset();
    expect(message(), 'Empty');
  });
}
