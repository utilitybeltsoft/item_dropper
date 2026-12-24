import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

import 'support/material_tooltip_finder.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple');
const List<ItemDropperRow<String>> _items = [
  ItemDropperGroupHeader(label: 'Fruit'),
  _apple,
  ItemDropperItem(value: 'b', label: 'Banana'),
  ItemDropperItem(value: 'd', label: 'Unavailable', isEnabled: false),
];

void main() {
  final guidelines = <String, AccessibilityGuideline>{
    'labels': labeledTapTargetGuideline,
    'android targets': androidTapTargetGuideline,
    'ios targets': iOSTapTargetGuideline,
    'contrast': textContrastGuideline,
  };
  for (final multi in [false, true]) {
    for (final dark in [false, true]) {
      for (final entry in guidelines.entries) {
        testWidgets('defaults meet ${entry.key}: multi=$multi dark=$dark', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          try {
            final controller = ItemDropperController();
            addTearDown(controller.dispose);
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData(
                  brightness: dark ? Brightness.dark : Brightness.light,
                ),
                home: Scaffold(
                  body: Center(
                    child: multi
                        ? MultiItemDropper<String>(
                            items: _items,
                            selectedItems: const [_apple],
                            onChanged: (_) {},
                            onAddItem: (text) =>
                                ItemDropperItem(value: text, label: text),
                            typingMode: ItemDropperTypingMode.searchButton,
                            controller: controller,
                            sizing: ItemDropperSizing(width: 420),
                          )
                        : SingleItemDropper<String>(
                            items: _items,
                            selectedItem: _apple,
                            onChanged: (_) {},
                            onAddItem: (text) =>
                                ItemDropperItem(value: text, label: text),
                            typingMode: ItemDropperTypingMode.searchButton,
                            controller: controller,
                            sizing: ItemDropperSizing(width: 420),
                          ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await expectLater(tester, meetsGuideline(entry.value));
            controller.open();
            await tester.pumpAndSettle();
            await expectLater(tester, meetsGuideline(entry.value));
            await tester.tap(
              find.widgetWithIcon(IconButton, Icons.keyboard_outlined),
            );
            await tester.pumpAndSettle();
            await expectLater(tester, meetsGuideline(entry.value));
            await tester.enterText(find.byType(TextField), 'New fruit');
            await tester.pumpAndSettle();
            expect(find.text('Add "New fruit"'), findsOneWidget);
            await expectLater(tester, meetsGuideline(entry.value));
          } finally {
            semantics.dispose();
          }
        });
      }
    }
  }
  for (final multi in [false, true]) {
    testWidgets(
      'small fonts keep labels but have limited targets: multi=$multi',
      (tester) async {
        final semantics = tester.ensureSemantics();
        const style = ItemDropperStyle(fieldTextStyle: TextStyle(fontSize: 10));
        const sizing = ItemDropperSizing(width: 300, itemHeight: 28);
        try {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: multi
                      ? MultiItemDropper<String>(
                          items: _items,
                          selectedItems: const [_apple],
                          onChanged: (_) {},
                          style: style,
                          sizing: sizing,
                        )
                      : SingleItemDropper<String>(
                          items: _items,
                          selectedItem: _apple,
                          onChanged: (_) {},
                          style: style,
                          sizing: sizing,
                        ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(
            (await androidTapTargetGuideline.evaluate(tester)).passed,
            isFalse,
          );
          expect(
            (await iOSTapTargetGuideline.evaluate(tester)).passed,
            isFalse,
          );
          await tester.tap(find.byIcon(Icons.arrow_drop_down));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.widgetWithText(InkWell, 'Banana')).height,
            28,
          );
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
  for (final fraction in [0.05, 0.95]) {
    testWidgets('chip removal accepts taps beyond its icon: corner=$fraction', (
      tester,
    ) async {
      List<ItemDropperItem<String>>? changed;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiItemDropper<String>(
              items: _items,
              selectedItems: const [_apple],
              onChanged: (value) => changed = value,
              sizing: ItemDropperSizing(width: 420),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final remove = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Remove Apple',
      );
      final rect = tester.getRect(remove);
      expect(rect.size, const Size.square(48));
      await tester.tapAt(
        rect.topLeft + Offset(rect.width * fraction, rect.height * fraction),
      );
      await tester.pumpAndSettle();
      expect(changed, isEmpty);
    });
  }
  for (final multi in [false, true]) {
    testWidgets('suffix control labels are localized: multi=$multi', (
      tester,
    ) async {
      const loc = ItemDropperLocalizations(
        clearButtonLabel: 'Effacer',
        openDropdownLabel: 'Ouvrir',
        closeDropdownLabel: 'Fermer',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: multi
                ? MultiItemDropper<String>(
                    items: _items,
                    onChanged: (_) {},
                    localizations: loc,
                    sizing: ItemDropperSizing(width: 420),
                  )
                : SingleItemDropper<String>(
                    items: _items,
                    onChanged: (_) {},
                    localizations: loc,
                    sizing: ItemDropperSizing(width: 420),
                  ),
          ),
        ),
      );
      expect(byMaterialTooltip('Effacer'), findsOneWidget);
      expect(byMaterialTooltip('Ouvrir'), findsOneWidget);
      await tester.tap(byMaterialTooltip('Ouvrir'));
      await tester.pumpAndSettle();
      expect(byMaterialTooltip('Fermer'), findsOneWidget);
      await tester.tap(byMaterialTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(byMaterialTooltip('Ouvrir'), findsOneWidget);
    });
  }
  for (final multi in [false, true]) {
    testWidgets(
      'standard field sizing provides accessible inner controls: multi=$multi',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: multi
                    ? MultiItemDropper<String>(
                        items: _items,
                        onChanged: (_) {},
                        typingMode: ItemDropperTypingMode.searchButton,
                        sizing: ItemDropperSizing(width: 420),
                      )
                    : SingleItemDropper<String>(
                        items: _items,
                        onChanged: (_) {},
                        typingMode: ItemDropperTypingMode.searchButton,
                        sizing: ItemDropperSizing(width: 420),
                      ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
