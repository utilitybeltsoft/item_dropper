import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/form_integration_demo.dart';

void main() {
  for (final width in [1000.0, 420.0]) {
    testWidgets('popup leaves demo controls reachable at width $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: FormIntegrationDemo())),
      );
      final popup = find.byWidgetPredicate(
        (widget) =>
            widget is CompositedTransformFollower &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith('follower_'),
      );
      Future<void> button(String key) async {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      for (final editor in ['single', 'multi']) {
        await button('${editor}Open');
        expect(popup, findsOneWidget);
        await button('${editor}Close');
        expect(popup, findsNothing);
      }
      expect(
        tester
            .widget<SingleItemDropper<String>>(
              find.byType(SingleItemDropper<String>),
            )
            .selectedItem,
        isNull,
      );
      expect(
        tester
            .widget<MultiItemDropper<String>>(
              find.byType(MultiItemDropper<String>),
            )
            .selectedItems,
        isEmpty,
      );

      await button('multiOpen');
      expect(popup, findsOneWidget);
      await button('validateForm');
      expect(popup, findsNothing);
      expect(find.text('Fix validation errors.'), findsOneWidget);
      expect(find.text('Choose a favorite fruit.'), findsOneWidget);
      expect(find.text('Choose at least two fruits.'), findsOneWidget);

      await button('multiOpen');
      expect(popup, findsOneWidget);
      await button('resetForm');
      expect(popup, findsNothing);
      expect(find.text('Fix validation errors.'), findsNothing);
      expect(find.text('Choose a favorite fruit.'), findsNothing);
      expect(find.text('Choose at least two fruits.'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('form validates, saves, autovalidates and resets both editors', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 1500));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: FormIntegrationDemo())),
    );
    Future<void> button(String key) async {
      final target = find.byKey(ValueKey(key));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> choose(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('follower_320.0')),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Validate and save'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a favorite fruit.'), findsOneWidget);
    expect(find.text('Choose at least two fruits.'), findsOneWidget);
    await button('singleOpen');
    await choose('Apple');
    expect(find.text('Choose a favorite fruit.'), findsNothing);
    await button('multiOpen');
    await choose('Apple');
    await choose('Banana');
    await tester.tap(find.text('Validate and save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved: Apple; Apple, Banana'), findsOneWidget);
    expect(find.text('Choose at least two fruits.'), findsNothing);
    await button('singleClear');
    expect(find.text('Choose a favorite fruit.'), findsOneWidget);
    await button('singleOpen');
    await tester.enterText(
      find.descendant(
        of: find.byType(SingleItemDropper<String>),
        matching: find.byType(TextField),
      ),
      'unfinished',
    );
    await tester.pumpAndSettle();
    expect(find.text('Single search: unfinished'), findsOneWidget);
    await button('multiOpen');
    await tester.enterText(
      find.descendant(
        of: find.byType(MultiItemDropper<String>),
        matching: find.byType(TextField),
      ),
      'unmatched',
    );
    await tester.pumpAndSettle();
    expect(find.text('Multi search: unmatched'), findsOneWidget);
    await button('multiClear');
    expect(
      tester
          .widget<MultiItemDropper<String>>(
            find.byType(MultiItemDropper<String>),
          )
          .selectedItems,
      isEmpty,
    );
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byType(MultiItemDropper<String>),
              matching: find.byType(TextField),
            ),
          )
          .controller!
          .text,
      isEmpty,
    );
    expect(find.text('Choose at least two fruits.'), findsOneWidget);
    await tester.tap(find.text('Reset form'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a favorite fruit.'), findsNothing);
    expect(find.text('Choose at least two fruits.'), findsNothing);
    expect(
      tester
          .widget<SingleItemDropper<String>>(
            find.byType(SingleItemDropper<String>),
          )
          .selectedItem,
      isNull,
    );
    expect(
      tester
          .widget<MultiItemDropper<String>>(
            find.byType(MultiItemDropper<String>),
          )
          .selectedItems,
      isEmpty,
    );
    for (final input in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(input.controller!.text, isEmpty);
    }
    await button('singleOpen');
    expect(find.byKey(const ValueKey('follower_320.0')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
