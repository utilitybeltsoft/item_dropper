import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_semantics.dart';

/// A locale whose announcements put the action before the item label.
class _SentenceLocalizations extends ItemDropperLocalizations {
  const _SentenceLocalizations();

  @override
  String formatItemSelected(String label) => 'Picked: $label';
  @override
  String formatItemRemoved(String label) => 'Removed: $label';
  @override
  String formatSelectedChipLabel(String label) => 'Chosen: $label';
  @override
  String formatMaxSelectionReached(int count) => 'Limit reached: $count';
  @override
  String formatDeleteDialogTitle(String label) => 'Remove entry [$label]?';
}

const apple = ItemDropperItem(value: 'a', label: 'Apple');
const banana = ItemDropperItem(value: 'b', label: 'Banana', isDeletable: true);
const sentences = _SentenceLocalizations();

Widget demo(bool multi, {int? maxSelected}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: multi
          ? MultiItemDropper<String>(
              items: const [apple, banana],
              onChanged: (_) {},
              onDeleteItem: (_) {},
              localizations: sentences,
              maxSelected: maxSelected,
              sizing: ItemDropperSizing(width: 300),
            )
          : SingleItemDropper<String>(
              items: const [apple, banana],
              onChanged: (_) {},
              onDeleteItem: (_) {},
              localizations: sentences,
              sizing: ItemDropperSizing(width: 300),
            ),
    ),
  ),
);

void main() {
  test('formatters retain all English defaults', () {
    const loc = ItemDropperLocalizations.english;
    expect(loc.formatAddItemLabel('Orange'), 'Add "Orange"');
    expect(loc.formatSelectedChipLabel('Apple'), 'Apple, selected');
    expect(loc.formatItemSelected('Apple'), 'Apple selected');
    expect(loc.formatItemRemoved('Apple'), 'Apple removed');
    expect(loc.formatMaxSelectionReached(2), 'Maximum 2 items selected');
    expect(loc.formatDeleteDialogTitle('Apple'), 'Delete "Apple"?');
  });

  test(
    'existing localization settings and literal labels remain supported',
    () {
      const loc = ItemDropperLocalizations(
        addItemPrefix: 'Créer [',
        addItemSuffix: ']',
        selectedSuffix: ' choisi',
        itemSelectedSuffix: ' sélectionné',
        itemRemovedSuffix: ' supprimé',
        maxSelectionReachedPrefix: 'Limite ',
        maxSelectionReachedSuffix: ' atteinte',
        deleteDialogTitle: '{label} / {label}',
      );
      expect(loc.formatAddItemLabel('Orange'), 'Créer [Orange]');
      expect(loc.formatSelectedChipLabel('Apple'), 'Apple choisi');
      expect(loc.formatItemSelected('Apple'), 'Apple sélectionné');
      expect(loc.formatItemRemoved('Apple'), 'Apple supprimé');
      expect(loc.formatMaxSelectionReached(2), 'Limite 2 atteinte');
      const label = r'A {label} "$1" \ fruit';
      expect(loc.formatDeleteDialogTitle(label), '$label / $label');
    },
  );

  test('legacy semantics helpers delegate to localization formatters', () {
    expect(
      ItemDropperSemantics.announceItemSelected(
        'Apple',
        localizations: sentences,
      ),
      'Picked: Apple',
    );
    expect(
      ItemDropperSemantics.announceItemRemoved(
        'Apple',
        localizations: sentences,
      ),
      'Removed: Apple',
    );
    expect(
      ItemDropperSemantics.formatSelectedChipLabel(
        'Apple',
        localizations: sentences,
      ),
      'Chosen: Apple',
    );
    expect(
      ItemDropperSemantics.announceMaxSelectionReached(
        2,
        localizations: sentences,
      ),
      'Limit reached: 2',
    );
  });

  for (final multi in [false, true]) {
    testWidgets(
      '${multi ? 'multi' : 'single'} formats selection and deletion through its locale',
      (tester) async {
        await tester.pumpWidget(demo(multi));
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.longPress(find.text('Banana').last);
        await tester.pumpAndSettle();
        expect(find.text('Remove entry [Banana]?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apple').last);
        await tester.pumpAndSettle();
        expect(find.text('Picked: Apple'), findsOneWidget);
        if (multi) {
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label == 'Chosen: Apple',
            ),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('multi formats removal and maximum-selection announcements', (
    tester,
  ) async {
    await tester.pumpWidget(demo(true, maxSelected: 2));
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Removed: Apple'), findsOneWidget);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banana').last);
    await tester.pumpAndSettle();
    expect(find.text('Limit reached: 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
