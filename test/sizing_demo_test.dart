import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper_demo/sizing_demo.dart';

Finder get _preview => find.byKey(const ValueKey('sizingPreview'));
Finder get _field => find
    .descendant(
      of: _preview,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).border != null,
      ),
    )
    .first;
Finder get _list => find.descendant(
  of: find.byType(CompositedTransformFollower),
  matching: find.byType(ListView),
);
Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _set(WidgetTester tester, String label, double value) async {
  final target = find.byWidgetPredicate((w) => w is Slider && w.label == label);
  await tester.ensureVisible(target);
  tester.widget<Slider>(target).onChanged!(value);
  await tester.pumpAndSettle();
}

Future<void> _start(WidgetTester tester, bool multi) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    const MaterialApp(home: Scaffold(body: SizingDemo())),
  );
  await tester.pumpAndSettle();
  if (multi) await _tap(tester, 'Multi-select preview');
}

Future<void> _open(WidgetTester tester) async {
  await tester.ensureVisible(_preview);
  await tester.tap(
    find.descendant(of: _preview, matching: find.byIcon(Icons.arrow_drop_down)),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.tap(
    find.descendant(of: _preview, matching: find.byIcon(Icons.arrow_drop_up)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('changing base height resizes an existing selected chip', (
    tester,
  ) async {
    await _start(tester, true);
    await _open(tester);
    await tester.tap(find.descendant(of: _list, matching: find.text('Apple')));
    await tester.pumpAndSettle();
    final chip = find
        .ancestor(
          of: find.descendant(of: _preview, matching: find.text('Apple')),
          matching: find.byType(GestureDetector),
        )
        .first;
    expect(tester.getSize(chip).height, 48);
    await _set(tester, 'Base content height', 36);
    expect(tester.getSize(chip).height, 36);
    // The input can wrap below the chip at the initial width.
    final height = tester.getSize(_field).height;
    expect(
      find.text('Measured field: 300.0 × ${height.toStringAsFixed(1)}'),
      findsOneWidget,
    );
    await _set(tester, 'Field width', 420);
    expect(find.text('Measured field: 420.0 × 46.0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final height in [700.0, 1600.0]) {
    testWidgets(
      'dialog stays at the top while options resize it: windowHeight=$height',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(1000, height));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const SizingDemo(),
                  ),
                  child: const Text('Open sizing'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open sizing'));
        await tester.pumpAndSettle();
        final surface = find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Material),
            )
            .first;
        final initial = tester.getRect(surface);
        expect(initial.top, 24);
        for (final enabled in [true, false]) {
          final target = find.text('Popup width override');
          await tester.ensureVisible(target);
          await tester.tap(target);
          // Check intermediate expansion frames as well as the settled layout.
          for (var frame = 0; frame < 6; frame++) {
            await tester.pump(const Duration(milliseconds: 40));
            expect(
              tester.getRect(surface).top,
              initial.top,
              reason: 'The popup width control must resize the dialog from the bottom.',
            );
          }
          await tester.pumpAndSettle();
          final bounds = tester.getRect(surface);
          expect(bounds.top, initial.top);
          expect(bounds.bottom, lessThanOrEqualTo(height - 24));
          if (enabled) {
            expect(bounds.height, greaterThanOrEqualTo(initial.height));
            if (height == 1600) {
              expect(bounds.height, greaterThan(initial.height));
            }
          }
          expect(tester.takeException(), isNull);
        }
        expect(tester.getRect(surface), initial);
        await _set(tester, 'Font size', 28);
        expect(tester.getRect(surface).top, initial.top);
        expect(
          tester.getRect(surface).bottom,
          greaterThanOrEqualTo(initial.bottom),
        );
        if (height == 1600) {
          expect(tester.getRect(surface).bottom, greaterThan(initial.bottom));
        }
        await _tap(tester, 'Reset sizing');
        expect(tester.getRect(surface), initial);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final multi in [false, true]) {
    testWidgets(
      'sizing starts with basic controls and package defaults: multi=$multi',
      (tester) async {
        await _start(tester, multi);
        final widget = tester.widget(_preview) as ItemDropperBase<String>;
        expect(widget.style.fieldTextStyle!.fontSize, 14);
        expect(widget.sizing.baseContentHeight, 48);
        expect(widget.sizing.width, 300);
        expect(tester.getSize(_field), const Size(300, 50));
        expect(tester.getRect(_preview), tester.getRect(_field));
        expect(find.byType(Slider), findsNWidgets(3));
        final heightSlider = tester
            .widgetList<Slider>(find.byType(Slider))
            .singleWhere((slider) => slider.label == 'Base content height');
        expect(heightSlider.min, 24);
        expect(heightSlider.max, 48);
        expect(heightSlider.divisions, 24);
        expect(find.byType(CheckboxListTile), findsOneWidget);
        expect(find.text('Popup width override'), findsOneWidget);
        expect(find.byType(ExpansionTile), findsNothing);
        expect(find.text('Advanced sizing'), findsNothing);
        expect(find.text('Fixed row height'), findsNothing);
        expect(find.text('Use parent width'), findsNothing);
        expect(find.textContaining('System text scale'), findsNothing);
        expect(find.text('Minimum field height'), findsNothing);
        expect(find.text('Field padding'), findsNothing);
        expect(find.byKey(const ValueKey('typingModeControl')), findsNothing);
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('sizingMeasurements')))
              .data,
          'Measured field: 300.0 × 50.0',
        );
      },
    );
    testWidgets('field and popup respect system text scaling: multi=$multi', (
      tester,
    ) async {
      await _start(tester, multi);
      expect(tester.getSize(_field).height, 50);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      await tester.pumpAndSettle();
      expect(tester.getSize(_field).height, 74);
      expect(find.text('Measured field: 300.0 × 74.0'), findsOneWidget);
      await _open(tester);
      expect(tester.widget<ListView>(_list).itemExtent, 74);
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'base height and font size resize field and popup rows: multi=$multi',
      (tester) async {
        await _start(tester, multi);
        await _set(tester, 'Base content height', 36);
        expect(tester.getSize(_field).height, 38);
        await _open(tester);
        expect(tester.widget<ListView>(_list).itemExtent, 38);
        await _close(tester);
        await _set(tester, 'Font size', 28);
        expect(tester.getSize(_field).height, 74);
        await _open(tester);
        expect(tester.widget<ListView>(_list).itemExtent, 74);
        await _close(tester);
        await _tap(tester, 'Reset sizing');
        final widget = tester.widget(_preview) as ItemDropperBase<String>;
        expect(widget.sizing.baseContentHeight, 48);
        expect(tester.getSize(_field).height, 50);
        await _open(tester);
        expect(tester.widget<ListView>(_list).itemExtent, 50);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets('wider popup does not change field height: multi=$multi', (
      tester,
    ) async {
      await _start(tester, multi);
      await _set(tester, 'Font size', 28);
      expect(tester.getSize(_field).height, 98);
      await _tap(tester, 'Popup width override');
      final widget = tester.widget(_preview);
      expect(
        multi
            ? (widget as MultiItemDropper<String>).sizing.popupWidth
            : (widget as SingleItemDropper<String>).sizing.popupWidth,
        420,
      );
      await _open(tester);
      expect(tester.getSize(_list).width, 420);
      await tester.tap(
        find.descendant(of: _list, matching: find.text('Banana')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Banana'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'reset restores field width and popup width defaults: multi=$multi',
      (tester) async {
        await _start(tester, multi);
        await _set(tester, 'Field width', 350);
        expect(tester.getSize(_field).width, 350);
        await _tap(tester, 'Popup width override');
        await _set(tester, 'Popup width', 500);
        await _open(tester);
        expect(tester.getSize(_list).width, 500);
        await _close(tester);
        await _tap(tester, 'Reset sizing');
        final widget = tester.widget(_preview) as ItemDropperBase<String>;
        expect(widget.sizing.itemHeight, isNull);
        expect(widget.sizing.popupWidth, isNull);
        expect(widget.sizing.width, 300);
        expect(tester.getSize(_field), const Size(300, 50));
        expect(tester.getRect(_preview), tester.getRect(_field));
        await _tap(tester, 'Popup width override');
        final widthSlider = tester
            .widgetList<Slider>(find.byType(Slider))
            .singleWhere((slider) => slider.label == 'Popup width');
        expect(widthSlider.value, 420);
        await _open(tester);
        expect(tester.getSize(_list).width, 420);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
