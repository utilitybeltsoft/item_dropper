import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/async_search_demo.dart';
import 'package:item_dropper_demo/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const debounce = Duration(milliseconds: 250);
  const delay = Duration(milliseconds: 600);
  final input = find.byType(TextField);

  Future<void> showDemo(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AsyncSearchDemo())),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a narrow tester can open and close a pending search', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    final button = find.text('Try async search');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    final field = find.descendant(
      of: find.byType(AsyncSearchDemo),
      matching: input,
    );
    await tester.tap(field);
    await tester.pump(debounce);
    expect(find.text('Loading…'), findsOneWidget);
    expect(find.text('1 request · All states'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.pump(delay);
    expect(find.byType(AsyncSearchDemo), findsNothing);
    expect(find.text('Loading…'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.text('Alabama'),
      ),
      findsNothing,
    );
  });

  testWidgets('rapid edits start one request and let the user select a match', (
    tester,
  ) async {
    await showDemo(tester);
    await tester.tap(input);
    await tester.pump();
    expect(find.text('Loading…'), findsOneWidget);
    for (final text in ['n', 'ne', 'New Y']) {
      await tester.enterText(input, text);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('0 requests'), findsOneWidget);
    }
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('1 request · “New Y”'), findsOneWidget);
    expect(find.text('Loading…'), findsOneWidget);
    await tester.pump(delay);
    await tester.pumpAndSettle();
    expect(find.text('New Jersey'), findsNothing);
    await tester.tap(find.text('New York'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller!.text, 'New York');
  });

  testWidgets('multi-select retries the failed query once and adds a chip', (
    tester,
  ) async {
    await showDemo(tester);
    await tester.tap(find.text('Multi-select'));
    await tester.pumpAndSettle();
    final fail = find.text('Fail next request');
    await tester.ensureVisible(fail);
    await tester.tap(fail);
    await tester.pumpAndSettle();
    await tester.enterText(input, 'tex');
    await tester.pump(debounce);
    await tester.pump(delay);
    await tester.pumpAndSettle();
    expect(find.text('1 request · “tex”'), findsOneWidget);
    expect(find.text('Search failed. Try again.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump(debounce);
    await tester.pump(delay);
    await tester.pumpAndSettle();
    expect(find.text('2 requests · “tex”'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    await tester.tap(find.text('Texas'));
    await tester.pump(debounce);
    await tester.pump(delay);
    await tester.pumpAndSettle();
    final field = find.byType(MultiItemDropper<String>);
    expect(
      tester
          .widget<MultiItemDropper<String>>(field)
          .selectedItems!
          .single
          .value,
      'tx',
    );
    expect(
      find.descendant(of: field, matching: find.text('Texas')),
      findsOneWidget,
    );
  });

  testWidgets('sliders change the time before and after a request starts', (
    tester,
  ) async {
    await showDemo(tester);
    // Tapping the middle of each slider sets it to half its maximum.
    await tester.tap(find.byType(Slider).first);
    await tester.tap(find.byType(Slider).last);
    await tester.pumpAndSettle();
    expect(find.text('1000 ms'), findsOneWidget);
    expect(find.text('500 ms'), findsOneWidget);
    await tester.tap(input);
    await tester.pump(const Duration(milliseconds: 499));
    expect(find.text('0 requests'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('1 request · All states'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 999));
    expect(find.text('Loading…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Alabama'), findsOneWidget);
  });
}
