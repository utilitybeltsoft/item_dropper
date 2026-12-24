import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

import 'support/material_tooltip_finder.dart';

const fruits = [
  ItemDropperItem(value: 'apple', label: 'Apple'),
  ItemDropperItem(value: 'banana', label: 'Banana'),
];

Widget demo({
  ItemDropperTypingMode typingMode = ItemDropperTypingMode.searchButton,
  bool enabled = true,
  ThemeData? theme,
  ValueChanged<ItemDropperItem<String>?>? onChanged,
}) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: Center(
        child: SingleItemDropper<String>(
          items: fruits,
          typingMode: typingMode,
          enabled: enabled,
          onChanged: onChanged ?? (_) {},
          sizing: ItemDropperSizing(width: 300),
        ),
      ),
    ),
  );
}

void main() {
  Future<void> expectIndicator(
    WidgetTester tester, {
    required bool prohibited,
  }) async {
    final indicator = find.byKey(
      const ValueKey('itemDropperKeyboardIndicator'),
    );
    expect(tester.getSize(indicator), const Size.square(48));
    final painter = tester.widget<CustomPaint>(indicator).painter!;
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder), const Size.square(48));
    final picture = recorder.endRecording();
    await tester.runAsync(() async {
      final image = await picture.toImage(48, 48);
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      // The outer ring exists in both states. Only the diagonal disappears.
      expect(bytes.getUint8((0 * 48 + 24) * 4 + 3), greaterThan(0));
      expect(
        bytes.getUint8((12 * 48 + 12) * 4 + 3),
        prohibited ? greaterThan(0) : equals(0),
      );
      image.dispose();
    });
    picture.dispose();
  }

  for (final material3 in [false, true]) {
    testWidgets(
      'keyboard circle renders with host theme (Material 3: $material3)',
      (tester) async {
        await tester.pumpWidget(
          demo(
            theme: ThemeData(
              useMaterial3: material3,
              iconButtonTheme: IconButtonThemeData(
                style: IconButton.styleFrom(
                  side: BorderSide.none,
                  shape: const RoundedRectangleBorder(),
                ),
              ),
            ),
          ),
        );
        final button = find.widgetWithIcon(IconButton, Icons.keyboard_outlined);
        expect(tester.getSize(button), const Size.square(48));
        await expectIndicator(tester, prohibited: true);
        expect(find.byIcon(Icons.block), findsNothing);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await expectIndicator(tester, prohibited: false);
        expect(tester.getSize(button), const Size.square(48));
      },
    );
  }
  testWidgets(
    'optional search preserves standard field height and toggle dimensions',
    (tester) async {
      await tester.pumpWidget(demo(typingMode: ItemDropperTypingMode.browse));
      final field = find.byType(TextField);
      final standardFieldSize = tester.getSize(field);
      await tester.pumpWidget(demo());
      expect(tester.getSize(field), standardFieldSize);
      Finder button() =>
          find.widgetWithIcon(IconButton, Icons.keyboard_outlined);
      final fieldSize = tester.getSize(field);
      final buttonSize = tester.getSize(button());
      expect(buttonSize, const Size.square(48));
      void expectBorderSpacing() {
        final fieldRect = tester.getRect(field);
        final buttonRect = tester.getRect(button());
        expect(buttonRect.left - fieldRect.left, 5);
        expect(buttonRect.center.dy, closeTo(fieldRect.center.dy, 0.5));
        expect(fieldRect.height, 48);
      }

      expectBorderSpacing();
      await expectIndicator(tester, prohibited: true);
      expect(find.byIcon(Icons.keyboard_hide), findsNothing);

      await tester.tap(button());
      await tester.pump();
      expect(find.byIcon(Icons.keyboard_outlined), findsOneWidget);
      await expectIndicator(tester, prohibited: false);
      expect(find.byIcon(Icons.keyboard_hide), findsNothing);
      expect(tester.getSize(field), fieldSize);
      expect(tester.getSize(button()), buttonSize);
      await tester.pumpAndSettle();
      expect(tester.getSize(field), fieldSize);
      expect(tester.getSize(button()), buttonSize);
      expectBorderSpacing();

      await tester.tap(button());
      await tester.pump();
      expect(find.byIcon(Icons.keyboard_outlined), findsOneWidget);
      await expectIndicator(tester, prohibited: true);
      expect(tester.getSize(field), fieldSize);
      expect(tester.getSize(button()), buttonSize);
      await tester.pumpAndSettle();
      expect(tester.getSize(field), fieldSize);
      expect(tester.getSize(button()), buttonSize);
      expectBorderSpacing();
    },
  );

  testWidgets(
    'browse without input, explicitly search, then reset on selection',
    (tester) async {
      ItemDropperItem<String>? selected;
      await tester.pumpWidget(demo(onChanged: (item) => selected = item));
      final field = find.byType(TextField);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).readOnly, isTrue);
      expect(tester.widget<TextField>(field).showCursor, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Banana'), findsOneWidget);

      await tester.tap(byMaterialTooltip('Enable search keyboard'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).readOnly, isFalse);
      expect(tester.widget<TextField>(field).showCursor, isTrue);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(field, 'ban');
      await tester.pumpAndSettle();
      expect(find.text('Apple'), findsNothing);
      expect(find.text('Banana'), findsOneWidget);
      await tester.tap(find.text('Banana'));
      await tester.pumpAndSettle();
      expect(selected?.value, 'banana');
      expect(tester.widget<TextField>(field).readOnly, isTrue);
      expect(tester.widget<TextField>(field).showCursor, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(byMaterialTooltip('Enable search keyboard'), findsOneWidget);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(find.text('Apple'), findsOneWidget);
    },
  );

  testWidgets('hide keyboard and outside dismissal reset optional search', (
    tester,
  ) async {
    await tester.pumpWidget(demo());
    final field = find.byType(TextField);
    await tester.tap(byMaterialTooltip('Enable search keyboard'));
    await tester.pumpAndSettle();
    await tester.tap(byMaterialTooltip('Hide search keyboard'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).readOnly, isTrue);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(byMaterialTooltip('Enable search keyboard'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).readOnly, isTrue);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('defaults and immediate typing remain compatible', (
    tester,
  ) async {
    await tester.pumpWidget(demo(typingMode: ItemDropperTypingMode.browse));
    expect(find.byIcon(Icons.keyboard_outlined), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
    await tester.pumpWidget(demo(typingMode: ItemDropperTypingMode.typing));
    expect(find.byIcon(Icons.keyboard_outlined), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isFalse);
  });

  testWidgets('disabled field cannot activate search', (tester) async {
    await tester.pumpWidget(demo(enabled: false));
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.keyboard_outlined),
          )
          .onPressed,
      isNull,
    );
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
    expect(tester.testTextInput.isVisible, isFalse);
  });
}
