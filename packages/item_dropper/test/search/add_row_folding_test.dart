import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  for (final multi in [false, true]) {
    for (final fold in <bool?>[null, true, false]) {
      testWidgets(
        'add row respects accent folding: multi=$multi policy=$fold',
        (tester) async {
          const item = ItemDropperItem(value: 'cafe', label: 'Café');
          final policy = fold == null
              ? null
              : ItemDropperSearch<String>(foldDiacritics: fold);
          ItemDropperItem<String> add(String text) =>
              ItemDropperItem(value: text, label: text);
          final Widget dropdown = multi
              ? MultiItemDropper<String>(
                  items: const [item],
                  typingMode: ItemDropperTypingMode.typing,
                  onChanged: (_) {},
                  onAddItem: add,
                  search: policy,
                )
              : SingleItemDropper<String>(
                  items: const [item],
                  typingMode: ItemDropperTypingMode.typing,
                  onChanged: (_) {},
                  onAddItem: add,
                  search: policy,
                );
          await tester.pumpWidget(MaterialApp(home: Scaffold(body: dropdown)));
          await tester.enterText(find.byType(TextField), 'cafe');
          await tester.pumpAndSettle();
          expect(
            find.text('Café'),
            fold == false ? findsNothing : findsOneWidget,
          );
          final addLabel = ItemDropperLocalizations.english.formatAddItemLabel(
            'cafe',
          );
          expect(
            find.text(addLabel),
            fold == false ? findsOneWidget : findsNothing,
          );
        },
      );
    }
  }
}
