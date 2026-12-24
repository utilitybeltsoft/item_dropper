import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

Finder _label(String value) => find.text(value, findRichText: true);

void main() {
  for (final multi in [false, true]) {
    testWidgets('in-place changes refresh an active search: multi=$multi', (
      tester,
    ) async {
      final items = [
        const ItemDropperItem<String>(value: 'a', label: 'Apple'),
        const ItemDropperItem<String>(value: 'b', label: 'Banana'),
      ];
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return multi
                    ? MultiItemDropper<String>(
                        typingMode: ItemDropperTypingMode.typing,
                        items: items,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 400),
                      )
                    : SingleItemDropper<String>(
                        items: items,
                        typingMode: ItemDropperTypingMode.typing,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 400),
                      );
              },
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Ap');
      await tester.pumpAndSettle();
      expect(_label('Apple'), findsOneWidget);
      rebuild(
        () => items.add(
          const ItemDropperItem<String>(value: 'c', label: 'Apricot'),
        ),
      );
      await tester.pumpAndSettle();
      expect(_label('Apricot'), findsOneWidget);

      // Same count and values, but different order, must refresh the cached result.
      rebuild(() => items.insert(0, items.removeLast()));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(_label('Apricot')).dy,
        lessThan(tester.getTopLeft(_label('Apple')).dy),
      );

      // Replacing an item at the same index/value must refresh normalized labels.
      rebuild(
        () => items[0] = const ItemDropperItem<String>(
          value: 'c',
          label: 'Applesauce',
        ),
      );
      await tester.pumpAndSettle();
      expect(_label('Apricot'), findsNothing);
      expect(_label('Applesauce'), findsOneWidget);

      rebuild(() => items.removeAt(1));
      await tester.pumpAndSettle();
      expect(_label('Apple'), findsNothing);
      expect(_label('Applesauce'), findsOneWidget);
      rebuild(items.clear);
      await tester.pumpAndSettle();
      expect(_label('Applesauce'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
