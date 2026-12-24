import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/single/single_select_scroll_coordinator.dart';

class _DetachedScrollController extends ScrollController {
  int checks = 0;
  @override
  bool get hasClients {
    checks++;
    return false;
  }
}

Widget list(ScrollController controller) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        height: 100,
        width: 200,
        child: ListView.builder(
          controller: controller,
          itemExtent: 30,
          itemCount: 30,
          itemBuilder: (_, index) => Text('Row $index'),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('field reset waits for the next frame', (tester) async {
    final popup = ScrollController();
    final field = ScrollController();
    final scrolling = SingleSelectScrollCoordinator(
      popupController: popup,
      fieldController: field,
      isMounted: () => true,
    );
    addTearDown(() {
      scrolling.dispose();
      popup.dispose();
      field.dispose();
    });
    await tester.pumpWidget(list(field));
    field.jumpTo(200);
    scrolling.resetFieldAfterFrame();
    expect(field.offset, 200);
    await tester.pump();
    expect(field.offset, 0);
  });

  testWidgets('selected row centering waits for popup layout', (tester) async {
    final popup = ScrollController();
    final field = ScrollController();
    final scrolling = SingleSelectScrollCoordinator(
      popupController: popup,
      fieldController: field,
      isMounted: () => true,
    );
    addTearDown(() {
      scrolling.dispose();
      popup.dispose();
      field.dispose();
    });
    scrolling.centerAfterLayout(10, () => 30);
    await tester.pump();
    await tester.pumpWidget(list(popup));
    expect(popup.offset, 265);
    expect(tester.takeException(), isNull);
  });

  for (final dispose in [false, true]) {
    testWidgets(
      'queued scroll work stops after ${dispose ? 'coordinator disposal' : 'owner unmount'}',
      (tester) async {
        final popup = _DetachedScrollController();
        final field = _DetachedScrollController();
        var mounted = true;
        final scrolling = SingleSelectScrollCoordinator(
          popupController: popup,
          fieldController: field,
          isMounted: () => mounted,
        );
        scrolling.centerAfterLayout(1, () => 30);
        scrolling.resetFieldAfterFrame();
        if (dispose) {
          scrolling.dispose();
        } else {
          mounted = false;
        }
        await tester.pump(const Duration(seconds: 1));
        expect(popup.checks, 0);
        expect(field.checks, 0);
        scrolling.dispose();
        popup.dispose();
        field.dispose();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
