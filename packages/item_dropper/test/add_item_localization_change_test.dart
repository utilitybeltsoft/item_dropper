import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_add_item_utils.dart';

const _translated = ItemDropperLocalizations(
  addItemPrefix: 'Créer «',
  addItemSuffix: '»',
);

void main() {
  test(
    'internal add rows preserve original text independently of localization',
    () {
      for (final text in ['Apple', '  Café "quoted" »  ', 'Créer «nested»']) {
        for (final locale in [ItemDropperLocalizations.english, _translated]) {
          final row = ItemDropperAddItemUtils.createAddItem<String>(
            text,
            const [],
            localizations: locale,
          );
          expect(row.label, locale.formatAddItemLabel(text));
          expect(
            ItemDropperAddItemUtils.extractSearchTextFromAddItem(row),
            text,
          );
        }
      }
    },
  );

  for (final multi in [false, true]) {
    testWidgets('pending add tap survives a language change: multi=$multi', (
      tester,
    ) async {
      const query = 'Café "quoted" »';
      var localizations = ItemDropperLocalizations.english;
      late StateSetter rebuild;
      final requests = <String>[];
      final selections = <ItemDropperItem<String>>[];
      ItemDropperItem<String> add(String text) {
        requests.add(text);
        return ItemDropperItem(value: text, label: text);
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setState) {
                rebuild = setState;
                return multi
                    ? MultiItemDropper<String>(
                        items: const [],
                        typingMode: ItemDropperTypingMode.typing,
                        localizations: localizations,
                        onAddItem: add,
                        onChanged: selections.addAll,
                        sizing: ItemDropperSizing(width: 350),
                      )
                    : SingleItemDropper<String>(
                        items: const [],
                        typingMode: ItemDropperTypingMode.typing,
                        localizations: localizations,
                        onAddItem: add,
                        onChanged: (item) {
                          if (item != null) selections.add(item);
                        },
                        sizing: ItemDropperSizing(width: 350),
                      );
              },
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      await tester.tap(field);
      await tester.enterText(field, query);
      await tester.pumpAndSettle();
      // Retain the row action, as a tap already being processed would do.
      final row = find.text(localizations.formatAddItemLabel(query));
      final pendingTap = tester
          .widget<InkWell>(
            find.ancestor(of: row, matching: find.byType(InkWell)).first,
          )
          .onTap!;
      rebuild(() => localizations = _translated);
      await tester.pumpAndSettle();
      expect(find.text(_translated.formatAddItemLabel(query)), findsOneWidget);
      pendingTap();
      await tester.pumpAndSettle();
      expect(requests, [query]);
      expect(selections.single.label, query);
      expect(tester.takeException(), isNull);
    });
  }
}
