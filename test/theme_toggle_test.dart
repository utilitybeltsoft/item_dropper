import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/main.dart';

void main() {
  testWidgets(
    'app theme toggle updates both dropdowns and preserves selections',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(2400, 2500));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(size: Size(2400, 2500)),
          child: MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final single = find
          .byWidgetPredicate(
            (widget) =>
                widget is SingleItemDropper<String> &&
                widget.hintText == 'Select a fruit...',
          )
          .first;
      final multi = find.byWidgetPredicate(
        (widget) =>
            widget is MultiItemDropper<String> && widget.maxSelected == 4,
      );
      final singleState = tester.state(single);
      final multiState = tester.state(multi);
      await tester.ensureVisible(single);
      await tester.tap(
        find.descendant(of: single, matching: find.byType(TextField)),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CompositedTransformFollower),
          matching: find.text('Apple'),
        ),
      );
      await tester.pumpAndSettle();
      final choice = tester.widget<MultiItemDropper<String>>(multi).items.first;
      await tester.ensureVisible(multi);
      await tester.tap(
        find.descendant(of: multi, matching: find.byType(TextField)),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CompositedTransformFollower),
          matching: find.text(choice.label),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.byKey(const ValueKey('testerDarkTheme'));
      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          mode,
        );
        for (final field in [single, multi]) {
          final theme = Theme.of(tester.element(field));
          expect(
            theme.brightness,
            mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
          );
          final decorated = find.descendant(
            of: field,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Container &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration! as BoxDecoration).gradient != null,
            ),
          );
          final decoration =
              tester.widget<Container>(decorated).decoration! as BoxDecoration;
          expect((decoration.gradient! as LinearGradient).colors, [
            theme.colorScheme.surface,
            theme.colorScheme.surfaceContainerLow,
          ]);
        }
        expect(tester.state(single), same(singleState));
        expect(tester.state(multi), same(multiState));
        expect(
          tester.widget<SingleItemDropper<String>>(single).selectedItem!.value,
          'apple',
        );
        expect(tester.widget<MultiItemDropper<String>>(multi).selectedItems, [
          choice,
        ]);
      }
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final sizing = find.text('Try dropdown sizing');
      await tester.ensureVisible(sizing);
      await tester.tap(sizing);
      await tester.pumpAndSettle();
      final sizingPreview = find.byKey(const ValueKey('sizingPreview'));
      expect(
        Theme.of(tester.element(sizingPreview)).brightness,
        Brightness.dark,
      );
      expect(
        tester
            .widget<SingleItemDropper<String>>(sizingPreview)
            .style
            .fieldDecoration,
        isNull,
      );
      await tester.tap(find.text('Multi-select preview'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(sizingPreview)).brightness,
        Brightness.dark,
      );
      expect(
        tester
            .widget<MultiItemDropper<String>>(sizingPreview)
            .style
            .fieldDecoration,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
