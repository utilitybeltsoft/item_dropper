import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:item_dropper/item_dropper.dart';

import 'support/native_test_helpers.dart';
import 'workflows/desktop_workflows.dart';
import 'workflows/search_workflows.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;

  testWidgets('tester app selects, cancels a draft, clears and changes theme', (
    tester,
  ) async {
    await startTester(tester);
    final single = find
        .byWidgetPredicate(
          (widget) =>
              widget is SingleItemDropper<String> &&
              widget.hintText == 'Select a fruit...',
        )
        .first;
    final field = find.descendant(of: single, matching: find.byType(TextField));
    await tester.ensureVisible(single);
    await tester.tap(field);
    await tester.pumpAndSettle();
    final popup = find.byType(CompositedTransformFollower);
    await tester.tap(find.descendant(of: popup, matching: find.text('Apple')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, 'Apple');

    await tester.tap(field);
    await tester.enterText(field, 'Appxx');
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('testerDarkTheme'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(tester.widget<TextField>(field).controller!.text, 'Apple');

    final multi = find.byWidgetPredicate(
      (widget) => widget is MultiItemDropper<String> && widget.maxSelected == 4,
    );
    await tester.ensureVisible(multi);
    await tester.tap(
      find.descendant(of: multi, matching: find.byType(TextField)),
    );
    await tester.pumpAndSettle();
    final choice = tester.widget<MultiItemDropper<String>>(multi).items.first;
    await tester.tap(
      find.descendant(of: popup, matching: find.text(choice.label)),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<MultiItemDropper<String>>(multi).selectedItems, [
      choice,
    ]);
    await tester.tap(
      find.descendant(of: multi, matching: find.byIcon(Icons.clear)),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<MultiItemDropper<String>>(multi).selectedItems,
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
  desktopWorkflows();
  searchWorkflows();
}
