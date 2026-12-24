import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_with_overlay.dart';

const items = [
  ItemDropperItem(value: 'apple', label: 'Apple'),
  ItemDropperItem(value: 'banana', label: 'Banana'),
];
const border = BoxDecoration(
  color: Colors.white,
  border: Border.fromBorderSide(BorderSide()),
);

Widget demo({
  double scale = 1,
  bool enabled = true,
  bool search = false,
  bool material3 = true,
  bool icons = true,
  GlobalKey? inputKey,
  ValueChanged<ItemDropperItem<String>?>? onChanged,
}) => MaterialApp(
  theme: ThemeData(useMaterial3: material3),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(
        size: const Size(800, 600),
        textScaler: TextScaler.linear(scale),
      ),
      child: Align(
        // Leave room below the field for the popup even at 6× text scale.
        alignment: const Alignment(0, -0.5),
        child: SingleItemDropper<String>(
          items: items,
          selectedItem: items.first,
          onChanged: onChanged ?? (_) {},
          inputKey: inputKey,
          enabled: enabled,
          typingMode: search
              ? ItemDropperTypingMode.searchButton
              : ItemDropperTypingMode.browse,
          showClearButton: icons,
          showDropdownPositionIcon: icons,
          sizing: const ItemDropperSizing(width: 257),
          style: ItemDropperStyle(
            fieldDecoration: border,
            fieldTextStyle: const TextStyle(fontSize: 10),
          ),
        ),
      ),
    ),
  ),
);

Finder get dropdown => find.byType(SingleItemDropper<String>);
Finder get visibleField => find.byWidgetPredicate(
  (widget) => widget is Container && widget.decoration == border,
);

void main() {
  for (final material3 in [false, true]) {
    testWidgets(
      'small font field size, centered text and selection (M3: $material3)',
      (tester) async {
        ItemDropperItem<String>? selected;
        await tester.pumpWidget(
          demo(material3: material3, onChanged: (item) => selected = item),
        );
        expect(tester.getSize(visibleField), const Size(257, 48 * 10 / 14 + 2));
        expect(tester.getSize(dropdown), tester.getSize(visibleField));
        final fieldRect = tester.getRect(visibleField);
        final textRect = tester.getRect(find.byType(EditableText));
        expect(textRect.center.dy, closeTo(fieldRect.center.dy, 0.5));
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Banana'));
        await tester.pumpAndSettle();
        expect(selected, items.last);
        expect(find.text('Banana'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('disabled field ignores field-edge and text taps', (
    tester,
  ) async {
    await tester.pumpWidget(demo(enabled: false));
    final rect = tester.getRect(dropdown);
    await tester.tapAt(Offset(rect.center.dx, rect.top + 2));
    await tester.pumpAndSettle();
    await tester.tapAt(rect.center);
    await tester.pumpAndSettle();
    expect(find.text('Banana'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isFalse,
    );
  });

  testWidgets('large text grows without clipping', (tester) async {
    await tester.pumpWidget(demo(scale: 4));
    expect(tester.getSize(visibleField).height, greaterThan(32));
    final editable = tester
        .state<EditableTextState>(find.byType(EditableText))
        .renderEditable;
    expect(
      editable.size.height,
      greaterThanOrEqualTo(editable.preferredLineHeight),
    );
    expect(
      tester.getSize(dropdown).height,
      greaterThanOrEqualTo(tester.getSize(visibleField).height),
    );
    expect(tester.takeException(), isNull);
  });

  for (final material3 in [false, true]) {
    testWidgets('search stays inside border and filters (M3: $material3)', (
      tester,
    ) async {
      await tester.pumpWidget(demo(search: true, material3: material3));
      final button = find.widgetWithIcon(IconButton, Icons.keyboard_outlined);
      expect(tester.getSize(button), const Size.square(48 * 10 / 14));
      final before = tester.getSize(visibleField);
      expect(
        tester.getRect(visibleField).contains(tester.getRect(button).topLeft),
        isTrue,
      );
      expect(
        tester
            .getRect(visibleField)
            .contains(tester.getRect(button).bottomRight),
        isTrue,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Ban');
      await tester.pumpAndSettle();
      expect(find.text('Banana'), findsOneWidget);
      expect(tester.getSize(visibleField), before);
      await tester.tap(find.text('Banana'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('clearing via suffix works with small text', (tester) async {
    var changed = false;
    ItemDropperItem<String>? selection = items.first;
    await tester.pumpWidget(
      demo(
        onChanged: (item) {
          changed = true;
          selection = item;
        },
      ),
    );
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(changed, isTrue);
    expect(selection, isNull);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets(
    'automatic controls scale padding with font and preserve the anchor',
    (tester) async {
      final inputKey = GlobalKey();
      await tester.pumpWidget(demo(search: true, inputKey: inputKey));
      expect(tester.getSize(visibleField).width, 257);
      expect(
        tester
            .widget<TextField>(find.byType(TextField))
            .decoration!
            .contentPadding,
        EdgeInsets.symmetric(horizontal: 12, vertical: 8 * 10 / 14),
      );
      expect(tester.widget<TextField>(find.byType(TextField)).key, inputKey);
      final boundsKey = tester
          .widget<ItemDropperWithOverlay>(find.byType(ItemDropperWithOverlay))
          .fieldKey;
      expect(
        tester.getRect(find.byKey(boundsKey)),
        tester.getRect(visibleField),
      );
      final fieldRect = tester.getRect(find.byType(TextField));
      final buttonRect = tester.getRect(
        find.widgetWithIcon(IconButton, Icons.keyboard_outlined),
      );
      expect(buttonRect.left - fieldRect.left, 5);
      expect(buttonRect.center.dy, closeTo(fieldRect.center.dy, 0.5));
      expect(tester.getSize(dropdown), tester.getSize(visibleField));
    },
  );

  testWidgets('an open popup follows text scaling', (tester) async {
    await tester.pumpWidget(demo());
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.pumpWidget(demo());
    await tester.pumpAndSettle();
    final popup = find.byWidgetPredicate(
      (widget) => widget is Material && widget.elevation == 4,
    );
    expect(
      tester.getRect(popup).top,
      closeTo(tester.getRect(visibleField).bottom + 4, 0.01),
    );
    expect(tester.getRect(popup).width, tester.getRect(visibleField).width);
    await tester.pumpWidget(demo(scale: 6));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(popup).top,
      closeTo(tester.getRect(visibleField).bottom + 4, 0.01),
    );
    expect(tester.takeException(), isNull);
  });
}
