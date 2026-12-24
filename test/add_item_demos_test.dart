import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper_demo/demos/add_item_demos.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Demo 9 alphabetizes new choices while preserving chip order', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AddMultiDemo())),
    );

    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    final input = find.byType(TextField);
    await tap(input);
    await tap(find.text('Date'));
    await tester.enterText(input, 'apricot');
    await tester.pumpAndSettle();
    await tap(find.text('Add "apricot"'));
    await tap(
      find.byWidgetPredicate(
        (widget) => widget is Tooltip && widget.message == 'Remove apricot',
      ),
    );

    final apricot = find.text('apricot').hitTestable();
    expect(apricot, findsOneWidget);
    final y = tester.getCenter(apricot).dy;
    expect(y, greaterThan(tester.getCenter(find.text('Apple')).dy));
    expect(y, lessThan(tester.getCenter(find.text('Banana')).dy));

    await tap(apricot);
    expect(find.text('Selected: Date, apricot'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
