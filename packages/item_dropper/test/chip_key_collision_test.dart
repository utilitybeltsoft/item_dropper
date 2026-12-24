import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/multi/smartwrap.dart';

import 'support/material_tooltip_finder.dart';

class _Value {
  const _Value(this.id);
  final int id;
  @override
  String toString() => 'same';
  @override
  int get hashCode => 1; // Hash collisions must not become key collisions either.
  @override
  bool operator ==(Object other) => other is _Value && other.id == id;
}

Widget _demo(
  List<ItemDropperItem<Object>> selected, {
  ValueChanged<List<ItemDropperItem<Object>>>? onChanged,
}) => MaterialApp(
  home: Scaffold(
    body: MultiItemDropper<Object>(
      items: selected,
      selectedItems: selected,
      isSelectionControlled: true,
      onChanged: onChanged ?? (_) {},
      sizing: ItemDropperSizing(width: 500),
    ),
  ),
);

List<Widget> _chips(WidgetTester tester) => tester
    .widget<SmartWrapWithFlexibleLast>(find.byType(SmartWrapWithFlexibleLast))
    .children
    .takeWhile((child) => child is Container)
    .toList();

void main() {
  for (final objects in [false, true]) {
    testWidgets(
      'distinct values sharing text have independent keys: objects=$objects',
      (tester) async {
        final first = ItemDropperItem<Object>(
          value: objects ? const _Value(1) : 1,
          label: 'First',
        );
        final second = ItemDropperItem<Object>(
          value: objects ? const _Value(2) : '1',
          label: 'Second',
        );
        final selected = [first, second];
        expect(first.value.toString(), second.value.toString());
        expect(first.value, isNot(second.value));
        await tester.pumpWidget(_demo(selected));
        expect(tester.takeException(), isNull);
        final chips = _chips(tester);
        expect(chips.length, 2);
        expect(chips[0].key, isNot(chips[1].key));
        final elements = [
          for (final chip in chips) tester.element(find.byKey(chip.key!)),
        ];
        // Reconstructed equal values and updated labels retain the corresponding
        // chip elements after a reorder, rather than transferring state by index.
        final reordered = [
          ItemDropperItem<Object>(
            value: objects ? const _Value(2) : '1',
            label: 'Second renamed',
          ),
          ItemDropperItem<Object>(
            value: objects ? const _Value(1) : 1,
            label: 'First renamed',
          ),
        ];
        await tester.pumpWidget(_demo(reordered));
        await tester.pumpAndSettle();
        final after = _chips(tester);
        expect(tester.element(find.byKey(after[0].key!)), same(elements[1]));
        expect(tester.element(find.byKey(after[1].key!)), same(elements[0]));
        expect(find.text('First renamed'), findsOneWidget);
        expect(find.text('Second renamed'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('duplicate controlled values have unique sibling keys', (
    tester,
  ) async {
    const a = ItemDropperItem<Object>(value: 'same', label: 'First');
    const b = ItemDropperItem<Object>(value: 'same', label: 'Second');
    await tester.pumpWidget(_demo([a, b, a]));
    expect(tester.takeException(), isNull);
    final keys = _chips(tester).map((chip) => chip.key).toList();
    expect(keys.length, 3);
    expect(keys.toSet().length, 3);
    await tester.pumpWidget(_demo([a, b, a]));
    await tester.pumpAndSettle();
    expect(_chips(tester).map((chip) => chip.key), keys);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing one string-colliding value preserves the other chip', (
    tester,
  ) async {
    const integer = ItemDropperItem<Object>(value: 1, label: 'Integer');
    const string = ItemDropperItem<Object>(value: '1', label: 'String');
    var selected = [integer, string];
    late StateSetter rebuild;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          rebuild = setState;
          return _demo(
            selected,
            onChanged: (value) => rebuild(() => selected = value),
          );
        },
      ),
    );
    await tester.tap(byMaterialTooltip('Remove Integer'));
    await tester.pumpAndSettle();
    expect(selected, [string]);
    expect(byMaterialTooltip('Remove Integer'), findsNothing);
    expect(byMaterialTooltip('Remove String'), findsOneWidget);
    expect(_chips(tester).length, 1);
    expect(tester.takeException(), isNull);
  });
}
