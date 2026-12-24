import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_search_controller.dart';

const a = ItemDropperItem(value: 'a', label: 'First');
const b = ItemDropperItem(value: 'b', label: 'Latest');

void main() {
  testWidgets('debounce starts only the last query and reports its result', (
    tester,
  ) async {
    final queries = <String>[];
    final response = Completer<List<ItemDropperItem<String>>>();
    var changes = 0;
    final controller = ItemDropperSearchController<String>(
      onChanged: () => changes++,
    );
    addTearDown(controller.dispose);
    final policy = ItemDropperSearch<String>(
      debounce: const Duration(milliseconds: 10),
      load: (query) {
        queries.add(query);
        return response.future;
      },
    );
    controller.request('old', policy);
    await tester.pump(const Duration(milliseconds: 9));
    controller.request(' New ', policy);
    await tester.pump(const Duration(milliseconds: 10));
    expect(queries, ['New']);
    expect(controller.isLoading, isTrue);
    response.complete([b]);
    await tester.pump(const Duration(milliseconds: 1));
    expect(controller.items, [b]);
    expect(controller.isLoading, isFalse);
    expect(changes, 1);
  });

  for (final staleError in [false, true]) {
    testWidgets(
      'stale ${staleError ? 'failure' : 'result'} cannot replace the latest query',
      (tester) async {
        final old = Completer<List<ItemDropperItem<String>>>();
        final latest = Completer<List<ItemDropperItem<String>>>();
        var changes = 0;
        final errors = <Object>[];
        final controller = ItemDropperSearchController<String>(
          onChanged: () => changes++,
        );
        addTearDown(controller.dispose);
        final policy = ItemDropperSearch<String>(
          debounce: Duration.zero,
          load: (q) => q == 'old' ? old.future : latest.future,
          onError: (error, _) => errors.add(error),
        );
        controller.request('old', policy);
        await tester.pump(const Duration(milliseconds: 1));
        controller.request('new', policy);
        await tester.pump(const Duration(milliseconds: 1));
        latest.complete([b]);
        await tester.pump(const Duration(milliseconds: 1));
        if (staleError) {
          old.completeError(StateError('obsolete'));
        } else {
          old.complete([a]);
        }
        await tester.pump(const Duration(milliseconds: 1));
        expect(controller.items, [b]);
        expect(controller.error, isNull);
        expect(errors, isEmpty);
        expect(changes, 1);
      },
    );
  }

  testWidgets(
    'synchronous loader errors are reported and the next query can recover',
    (tester) async {
      final errors = <Object>[];
      final controller = ItemDropperSearchController<String>(onChanged: () {});
      addTearDown(controller.dispose);
      final policy = ItemDropperSearch<String>(
        debounce: Duration.zero,
        load: (q) {
          if (q == 'bad') throw StateError('failed');
          return Future.value([b]);
        },
        onError: (e, _) => errors.add(e),
      );
      controller.request('bad', policy);
      await tester.pump(const Duration(milliseconds: 1));
      expect(controller.error, isA<StateError>());
      expect(errors, hasLength(1));
      controller.request('good', policy);
      await tester.pump(const Duration(milliseconds: 1));
      expect(controller.error, isNull);
      expect(controller.items, [b]);
    },
  );

  testWidgets('retry repeats the failed query and reports loading/results', (
    tester,
  ) async {
    var attempts = 0;
    var changes = 0;
    final controller = ItemDropperSearchController<String>(
      onChanged: () => changes++,
    );
    addTearDown(controller.dispose);
    final policy = ItemDropperSearch<String>(
      debounce: Duration.zero,
      load: (query) {
        expectSync(query, 'same query');
        if (attempts++ == 0) throw StateError('offline');
        return Future.value([b]);
      },
    );

    controller.request('same query', policy);
    await tester.pump(const Duration(milliseconds: 1));
    expect(controller.error, isA<StateError>());
    expect(changes, 1);

    controller.retry();
    expect(controller.error, isNull);
    expect(controller.isLoading, isTrue);
    expect(changes, 2);
    await tester.pump(const Duration(milliseconds: 1));
    expect(controller.items, [b]);
    expect(controller.isLoading, isFalse);
    expect(attempts, 2);
    expect(changes, 3);
  });

  testWidgets('removing an item during debounce reloads the active query', (
    tester,
  ) async {
    final queries = <String>[];
    final controller = ItemDropperSearchController<String>(onChanged: () {});
    addTearDown(controller.dispose);
    final policy = ItemDropperSearch<String>(
      debounce: const Duration(milliseconds: 100),
      load: (query) async {
        queries.add(query);
        return [b];
      },
    );

    controller.request('query', policy);
    await tester.pump(const Duration(milliseconds: 50));
    controller.removeItem('removed');
    expect(controller.isLoading, isTrue);
    expect(controller.items, isEmpty);
    await tester.pump(const Duration(milliseconds: 100));
    expect(queries, ['query']);
    expect(controller.items, [b]);

    controller.request('query', policy);
    await tester.pump(const Duration(milliseconds: 100));
    expect(queries, ['query']);
    expect(controller.items, [b]);
  });

  for (final dispose in [false, true]) {
    testWidgets(
      '${dispose ? 'disposal' : 'cancellation'} ignores an in-flight result',
      (tester) async {
        final response = Completer<List<ItemDropperItem<String>>>();
        var changes = 0;
        final controller = ItemDropperSearchController<String>(
          onChanged: () => changes++,
        );
        final policy = ItemDropperSearch<String>(
          debounce: Duration.zero,
          load: (_) => response.future,
        );
        controller.request('', policy);
        await tester.pump(const Duration(milliseconds: 1));
        if (dispose) {
          controller.dispose();
        } else {
          controller.cancel();
        }
        response.complete([a]);
        await tester.pump(const Duration(milliseconds: 1));
        expect(changes, 0);
        expect(controller.items, isEmpty);
        controller.dispose();
      },
    );
  }

  testWidgets(
    'changing loader policy invalidates a pending response for the same query',
    (tester) async {
      final old = Completer<List<ItemDropperItem<String>>>();
      final controller = ItemDropperSearchController<String>(onChanged: () {});
      addTearDown(controller.dispose);
      controller.request(
        'query',
        ItemDropperSearch(debounce: Duration.zero, load: (_) => old.future),
      );
      await tester.pump(const Duration(milliseconds: 1));
      controller.request(
        'query',
        ItemDropperSearch(debounce: Duration.zero, load: (_) async => [b]),
      );
      await tester.pump(const Duration(milliseconds: 1));
      old.complete([a]);
      await tester.pump(const Duration(milliseconds: 1));
      expect(controller.items, [b]);
    },
  );
  testWidgets('equivalent policy rebuild does not restart a pending debounce', (
    tester,
  ) async {
    var loads = 0;
    Future<List<ItemDropperItem<String>>> load(String _) async {
      loads++;
      return [a];
    }

    final controller = ItemDropperSearchController<String>(onChanged: () {});
    addTearDown(controller.dispose);
    controller.request(
      'q',
      ItemDropperSearch(
        load: load,
        debounce: const Duration(milliseconds: 100),
      ),
    );
    await tester.pump(const Duration(milliseconds: 60));
    controller.updatePolicy(
      ItemDropperSearch(
        load: load,
        debounce: const Duration(milliseconds: 100),
        highlightMatches: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));
    expect(loads, 1);
    expect(controller.items, [a]);
  });

  testWidgets('debounce changes reschedule only work that has not started', (
    tester,
  ) async {
    var loads = 0;
    Future<List<ItemDropperItem<String>>> load(String _) async {
      loads++;
      return [a];
    }

    final controller = ItemDropperSearchController<String>(onChanged: () {});
    addTearDown(controller.dispose);
    controller.request(
      'q',
      ItemDropperSearch(
        load: load,
        debounce: const Duration(milliseconds: 100),
      ),
    );
    await tester.pump(const Duration(milliseconds: 40));
    controller.updatePolicy(
      ItemDropperSearch(load: load, debounce: const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 19));
    expect(loads, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(loads, 1);
    expect(controller.items, [a]);
    controller.request(
      'q',
      ItemDropperSearch(
        load: load,
        debounce: const Duration(milliseconds: 200),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(loads, 1);
    expect(controller.items, [a]);
  });

  testWidgets(
    'in-flight failures use the latest error callback without restarting',
    (tester) async {
      final result = Completer<List<ItemDropperItem<String>>>();
      final errors = <String>[];
      var loads = 0;
      Future<List<ItemDropperItem<String>>> load(String _) {
        loads++;
        return result.future;
      }

      final controller = ItemDropperSearchController<String>(onChanged: () {});
      addTearDown(controller.dispose);
      controller.request(
        'q',
        ItemDropperSearch(
          load: load,
          debounce: Duration.zero,
          onError: (_, _) => errors.add('old'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1));
      expect(loads, 1);
      controller.updatePolicy(
        ItemDropperSearch(
          load: load,
          debounce: Duration.zero,
          onError: (_, _) => errors.add('new'),
        ),
      );
      result.completeError(StateError('failure'));
      await tester.pump(const Duration(milliseconds: 1));
      expect(loads, 1);
      expect(errors, ['new']);
      expect(controller.error, isA<StateError>());
      controller.request(
        'q',
        ItemDropperSearch(load: load, debounce: Duration.zero),
      );
      await tester.pump(const Duration(milliseconds: 1));
      expect(loads, 1);
      expect(controller.error, isA<StateError>());
    },
  );
}
