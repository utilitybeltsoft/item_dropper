import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/search_features_demo.dart';
import 'package:item_dropper_demo/main.dart';

void main() {
  testWidgets('main tester opens the search-features dialog', (tester) async {
    await tester.binding.setSurfaceSize(const Size(2400, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: DropdownTestPage()));
    await tester.tap(find.text('Try search features'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchFeaturesDemo), findsOneWidget);
    expect(find.byKey(const ValueKey('searchFoldDiacritics')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('searchHighlightMatches')),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchFeaturesDemo), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final multi in [false, true]) {
    for (final folding in [false, true]) {
      testWidgets(
        'highlight and folding switches remain independent: multi=$multi folding=$folding',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(1000, 1000));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            const MaterialApp(home: Scaffold(body: SearchFeaturesDemo())),
          );
          final foldControl = find.byKey(
            const ValueKey('searchFoldDiacritics'),
          );
          final highlightControl = find.byKey(
            const ValueKey('searchHighlightMatches'),
          );
          final preview = find.byKey(
            ValueKey(multi ? 'searchMultiPreview' : 'searchSinglePreview'),
          );
          final input = find.descendant(
            of: preview,
            matching: find.byType(TextField),
          );
          void expectPolicy(bool fold, bool highlight) {
            final single = tester
                .widget<SingleItemDropper<String>>(
                  find.byKey(const ValueKey('searchSinglePreview')),
                )
                .search!;
            final multiple = tester
                .widget<MultiItemDropper<String>>(
                  find.byKey(const ValueKey('searchMultiPreview')),
                )
                .search!;
            expect(single.foldDiacritics, fold);
            expect(single.highlightMatches, highlight);
            expect(multiple.foldDiacritics, fold);
            expect(multiple.highlightMatches, highlight);
          }

          expectPolicy(true, true);
          if (!folding) {
            await tester.tap(foldControl);
            await tester.pumpAndSettle();
          }
          expectPolicy(folding, true);
          await tester.enterText(input, folding ? 'cafe' : 'caf');
          await tester.pumpAndSettle();
          final text = tester.widget<Text>(find.text('Café'));
          expect(text.textSpan!.toPlainText(), 'Café');
          final match = (text.textSpan! as TextSpan).children!
              .cast<TextSpan>()
              .where((span) => span.style != null)
              .single;
          expect(match.text, folding ? 'Café' : 'Caf');
          // Larger accessible rows can place the popup above the field, over
          // the settings. Close it before interacting with those controls.
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          await tester.tap(foldControl);
          await tester.pumpAndSettle();
          expectPolicy(!folding, true);
          await tester.tap(highlightControl);
          await tester.pumpAndSettle();
          expectPolicy(!folding, false);
          await tester.enterText(input, 'caf');
          await tester.pumpAndSettle();
          expect(tester.widget<Text>(find.text('Café')).textSpan, isNull);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('folding control exercises both previews: multi=$multi', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SearchFeaturesDemo())),
      );
      final preview = find.byKey(
        ValueKey(multi ? 'searchMultiPreview' : 'searchSinglePreview'),
      );
      final input = find.descendant(
        of: preview,
        matching: find.byType(TextField),
      );
      await tester.enterText(input, 'cafe');
      await tester.pumpAndSettle();
      expect(find.text('Café'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('searchFoldDiacritics')));
      await tester.pumpAndSettle();
      await tester.enterText(input, 'cafe');
      await tester.pumpAndSettle();
      expect(find.text('Café'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('searchFoldDiacritics')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SingleItemDropper<String>>(
              find.byKey(const ValueKey('searchSinglePreview')),
            )
            .search!
            .foldDiacritics,
        isTrue,
      );
      expect(
        tester
            .widget<MultiItemDropper<String>>(
              find.byKey(const ValueKey('searchMultiPreview')),
            )
            .search!
            .foldDiacritics,
        isTrue,
      );
      await tester.enterText(input, 'cafe');
      await tester.pumpAndSettle();
      expect(find.text('Café'), findsOneWidget);
      await tester.tap(find.text('Café'));
      await tester.pumpAndSettle();
      if (multi) {
        expect(
          tester
              .widget<MultiItemDropper<String>>(preview)
              .selectedItems!
              .single
              .label,
          'Café',
        );
      } else {
        expect(
          tester.widget<SingleItemDropper<String>>(preview).selectedItem!.label,
          'Café',
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
