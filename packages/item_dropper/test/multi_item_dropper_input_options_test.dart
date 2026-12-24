import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
];
const decoration = BoxDecoration(
  color: Colors.white,
  border: Border.fromBorderSide(BorderSide()),
);

Widget demo({
  ItemDropperTypingMode typingMode = ItemDropperTypingMode.typing,
  bool enabled = true,
  double scale = 1,
  int? maxSelected,
  List<ItemDropperItem<String>> selected = const [],
  double width = 300,
  bool material3 = true,
  ValueChanged<List<ItemDropperItem<String>>>? onChanged,
}) => MaterialApp(
  theme: ThemeData(useMaterial3: material3),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(
        size: const Size(800, 600),
        textScaler: TextScaler.linear(scale),
      ),
      child: Center(
        child: MultiItemDropper<String>(
          items: items,
          onChanged: onChanged ?? (_) {},
          typingMode: typingMode,
          enabled: enabled,
          selectedItems: selected,
          maxSelected: maxSelected,
          sizing: ItemDropperSizing(width: width),
          style: ItemDropperStyle(
            fieldTextStyle: const TextStyle(fontSize: 10),
            fieldDecoration: decoration,
          ),
        ),
      ),
    ),
  ),
);

Finder get field => find.byWidgetPredicate(
  (widget) => widget is Container && widget.decoration == decoration,
);
Finder get dropdown => find.byType(MultiItemDropper<String>);
Finder get keyboardButton =>
    find.widgetWithIcon(IconButton, Icons.keyboard_outlined);
TextField input(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

void main() {
  testWidgets(
    'explicit typing stays enabled and omits the optional keyboard control',
    (tester) async {
      await tester.pumpWidget(demo());
      expect(input(tester).readOnly, isFalse);
      expect(keyboardButton, findsNothing);
      final size = tester.getSize(field);
      await tester.pumpWidget(demo());
      expect(input(tester).readOnly, isFalse);
      expect(keyboardButton, findsNothing);
      expect(tester.getSize(field), size);
    },
  );

  testWidgets(
    'browse-only multi-select chooses chips without requesting typing',
    (tester) async {
      List<ItemDropperItem<String>>? chosen;
      await tester.pumpWidget(
        demo(
          typingMode: ItemDropperTypingMode.browse,
          onChanged: (items) => chosen = items,
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(input(tester).readOnly, isTrue);
      expect(input(tester).showCursor, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(find.text('Banana').last);
      await tester.pumpAndSettle();
      expect(chosen, [items.last]);
      expect(tester.testTextInput.isVisible, isFalse);
    },
  );

  for (final material3 in [false, true]) {
    testWidgets(
      'optional typing activates explicitly and resets on close (M3: $material3)',
      (tester) async {
        await tester.pumpWidget(
          demo(
            typingMode: ItemDropperTypingMode.searchButton,
            material3: material3,
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(input(tester).readOnly, isTrue);
        expect(tester.testTextInput.isVisible, isFalse);
        expect(tester.getSize(keyboardButton), Size.square(48 * 10 / 14));
        await tester.tap(keyboardButton);
        await tester.pumpAndSettle();
        expect(input(tester).readOnly, isFalse);
        expect(tester.testTextInput.isVisible, isTrue);
        await tester.enterText(find.byType(TextField), 'Ban');
        await tester.pumpAndSettle();
        expect(find.text('Apple'), findsNothing);
        expect(find.text('Banana'), findsOneWidget);
        await tester.tap(find.text('Banana'));
        await tester.pumpAndSettle();
        // Multi-select stays open for more choices; closing ends temporary typing.
        expect(input(tester).readOnly, isFalse);
        await tester.tap(keyboardButton);
        await tester.pumpAndSettle();
        expect(input(tester).readOnly, isTrue);
        expect(tester.testTextInput.isVisible, isFalse);
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(input(tester).readOnly, isTrue);
        await tester.tap(keyboardButton);
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(input(tester).readOnly, isTrue);
      },
    );
  }

  testWidgets('the max-selected close resets temporary typing', (tester) async {
    await tester.pumpWidget(
      demo(typingMode: ItemDropperTypingMode.searchButton, maxSelected: 1),
    );
    await tester.tap(keyboardButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple').last);
    await tester.pumpAndSettle();
    expect(input(tester).readOnly, isTrue);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets(
    'parent keyboard and enabled changes reset temporary activation',
    (tester) async {
      await tester.pumpWidget(
        demo(typingMode: ItemDropperTypingMode.searchButton),
      );
      await tester.tap(keyboardButton);
      await tester.pumpAndSettle();
      expect(input(tester).readOnly, isFalse);
      await tester.pumpWidget(demo(typingMode: ItemDropperTypingMode.browse));
      await tester.pumpAndSettle();
      expect(input(tester).readOnly, isTrue);
      expect(keyboardButton, findsNothing);
      await tester.pumpWidget(
        demo(typingMode: ItemDropperTypingMode.searchButton, enabled: false),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(keyboardButton).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('large text and selected chips grow without clipping', (
    tester,
  ) async {
    await tester.pumpWidget(demo());
    final initial = tester.getSize(field).height;
    await tester.pumpWidget(demo(scale: 4, selected: [items.first]));
    await tester.pumpAndSettle();
    expect(tester.getSize(field).height, greaterThan(initial));
    final editable = tester
        .state<EditableTextState>(find.byType(EditableText))
        .renderEditable;
    expect(
      editable.size.height,
      greaterThanOrEqualTo(editable.preferredLineHeight),
    );
  });

  testWidgets('narrow fields never clip wrapped selected chips', (
    tester,
  ) async {
    final selected = List.generate(
      6,
      (i) => ItemDropperItem(value: '$i', label: 'Item $i'),
    );
    await tester.pumpWidget(demo(width: 180, selected: selected));
    await tester.pumpAndSettle();
    expect(tester.getSize(field).height, greaterThan(48));
    expect(tester.getSize(dropdown).height, tester.getSize(field).height);
    expect(find.text('Item 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
