import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(
    value: 'long',
    label: 'A long descriptive label for a narrow field',
  ),
  ItemDropperItem(value: 'other', label: 'Another long descriptive label'),
];
final _popup = find.byWidgetPredicate(
  (widget) =>
      widget is CompositedTransformFollower &&
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('follower_'),
);
final _field = find.descendant(
  of: find.byKey(const ValueKey('dropdown')),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration! as BoxDecoration).gradient != null,
  ),
);

Widget _host({
  required Widget child,
  double parentWidth = 240,
  double left = 30,
  TextDirection direction = TextDirection.ltr,
  double viewportWidth = 800,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(viewportWidth, 600),
      padding: const EdgeInsets.symmetric(horizontal: 20),
    ),
    child: Directionality(
      textDirection: direction,
      child: Material(
        child: Stack(
          children: [
            Positioned(
              left: left,
              top: 100,
              child: SizedBox(
                width: parentWidth,
                child: Align(alignment: Alignment.centerLeft, child: child),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

Widget _dropdown({
  required bool multi,
  required ItemDropperController controller,
  double? width,
  double? popupWidth,
  ItemDropperSearch<String>? search,
  bool atMax = false,
  ValueChanged<List<ItemDropperItem<String>>>? onChanged,
}) => multi
    ? MultiItemDropper<String>(
        typingMode: ItemDropperTypingMode.typing,
        key: const ValueKey('dropdown'),
        items: _items,
        controller: controller,
        selectedItems: atMax ? [_items.first] : null,
        maxSelected: atMax ? 1 : null,
        search: search,
        onChanged: onChanged ?? (_) {},
        sizing: ItemDropperSizing(width: width, popupWidth: popupWidth),
      )
    : SingleItemDropper<String>(
        key: const ValueKey('dropdown'),
        items: _items,
        controller: controller,
        typingMode: ItemDropperTypingMode.typing,
        search: search,
        onChanged: (value) => onChanged?.call(value == null ? [] : [value]),
        sizing: ItemDropperSizing(width: width, popupWidth: popupWidth),
      );

void main() {
  test(
    'field width is optional and popup width defaults to field matching',
    () {
      final single = SingleItemDropper<String>(
        items: _items,
        onChanged: (_) {},
      );
      final multi = MultiItemDropper<String>(items: _items, onChanged: (_) {});
      expect(single.sizing.width, isNull);
      expect(multi.sizing.width, isNull);
      expect(single.sizing.popupWidth, isNull);
      expect(multi.sizing.popupWidth, isNull);
      for (final invalid in [0.0, -1.0, double.infinity, double.nan]) {
        expect(
          () => SingleItemDropper<String>(
            items: _items,
            onChanged: (_) {},
            sizing: ItemDropperSizing(popupWidth: invalid),
          ),
          throwsAssertionError,
        );
        expect(
          () => MultiItemDropper<String>(
            items: _items,
            onChanged: (_) {},
            sizing: ItemDropperSizing(popupWidth: invalid),
          ),
          throwsAssertionError,
        );
      }
    },
  );

  test('automatic field width uses null and rejects infinite widths', () {
    for (final invalid in [-1.0, double.infinity, double.nan]) {
      expect(() => ItemDropperSizing(width: invalid), throwsAssertionError);
    }
  });

  for (final multi in [false, true]) {
    for (final popupWidth in <double?>[null, 900]) {
      testWidgets(
        'oversized popup fits the viewport: multi=$multi popup=$popupWidth',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            _host(
              parentWidth: 500,
              viewportWidth: 400,
              child: _dropdown(
                multi: multi,
                controller: controller,
                width: 500,
                popupWidth: popupWidth,
              ),
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          final bounds = tester.getRect(
            find.descendant(of: _popup, matching: find.byType(Material)).first,
          );
          expect(bounds.width, 360);
          expect(bounds.left, greaterThanOrEqualTo(20));
          expect(bounds.right, lessThanOrEqualTo(380));
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets('omitted width works in Expanded: multi=$multi', (
      tester,
    ) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          parentWidth: 400,
          child: Row(
            children: [
              const SizedBox(width: 100),
              Expanded(
                child: _dropdown(multi: multi, controller: controller),
              ),
            ],
          ),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      expect(tester.getSize(_field).width, 300);
      expect(tester.getSize(_popup).width, 300);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'omitted width uses fallback in an unbounded Row: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _host(
            parentWidth: 400,
            child: Row(
              children: [_dropdown(multi: multi, controller: controller)],
            ),
          ),
        );
        expect(tester.getSize(_field).width, 240);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'open popup refits after viewport and direction changes: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        var viewport = 800.0;
        var direction = TextDirection.ltr;
        late StateSetter rebuild;
        final child = _dropdown(
          multi: multi,
          controller: controller,
          width: 140,
          popupWidth: 370,
        );
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return _host(
                left: viewport - 170,
                parentWidth: 140,
                viewportWidth: viewport,
                direction: direction,
                child: child,
              );
            },
          ),
        );
        Rect popupRect() => tester.getRect(
          find.descendant(of: _popup, matching: find.byType(Material)).first,
        );
        controller.open();
        await tester.pumpAndSettle();
        expect(popupRect().right, 780);
        rebuild(() => viewport = 640);
        await tester.pumpAndSettle();
        expect(popupRect().right, 620);
        rebuild(() => direction = TextDirection.rtl);
        await tester.pumpAndSettle();
        expect(popupRect().right, tester.getRect(_field).right);
        expect(popupRect().width, 370);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'parent width and popup width update while open: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        var parentWidth = 240.0;
        double? width;
        double? popupWidth;
        late StateSetter rebuild;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return _host(
                parentWidth: parentWidth,
                child: _dropdown(
                  multi: multi,
                  controller: controller,
                  width: width,
                  popupWidth: popupWidth,
                ),
              );
            },
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).width, 240);
        expect(tester.getSize(_popup).width, 240);
        await tester.enterText(find.byType(TextField), 'long');
        await tester.pumpAndSettle();
        final inputState = tester.state(find.byType(TextField));
        final originalInput = tester.widget<TextField>(find.byType(TextField));
        final editingValue = originalInput.controller!.value;
        final editableState = tester.state(find.byType(EditableText));
        void expectInputPreserved() {
          final input = tester.widget<TextField>(find.byType(TextField));
          expect(tester.state(find.byType(TextField)), same(inputState));
          expect(tester.state(find.byType(EditableText)), same(editableState));
          expect(input.controller, same(originalInput.controller));
          expect(input.focusNode, same(originalInput.focusNode));
          expect(input.controller!.text, 'long');
          expect(input.controller!.value, editingValue);
          expect(input.focusNode!.hasFocus, isTrue);
          expect(find.text('Another long descriptive label'), findsOneWidget);
        }

        rebuild(() => parentWidth = 360);
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).width, 360);
        expect(tester.getSize(_popup).width, 360);
        rebuild(() => width = 180);
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).width, 180);
        expect(tester.getSize(_popup).width, 180);
        expectInputPreserved();
        rebuild(() => width = null);
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).width, 360);
        expect(tester.getSize(_popup).width, 360);
        expectInputPreserved();
        rebuild(() => width = 180);
        await tester.pumpAndSettle();
        expectInputPreserved();
        rebuild(() => popupWidth = 420);
        await tester.pumpAndSettle();
        expect(tester.getSize(_field).width, 180);
        expect(tester.getSize(_popup).width, 420);
        expect(tester.state(find.byType(TextField)), same(inputState));
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'long',
        );
        expect(
          tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'default field preserves editing across width modes: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        double? width;
        late StateSetter rebuild;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (_, setState) {
              rebuild = setState;
              return _host(
                parentWidth: 360,
                child: _dropdown(
                  multi: multi,
                  controller: controller,
                  width: width,
                ),
              );
            },
          ),
        );
        controller.open();
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'long');
        await tester.pumpAndSettle();
        final inputState = tester.state(find.byType(TextField));
        final editableState = tester.state(find.byType(EditableText));
        final input = tester.widget<TextField>(find.byType(TextField));
        final value = input.controller!.value;
        for (final next in <double?>[180.0, null, 220.0]) {
          rebuild(() => width = next);
          await tester.pumpAndSettle();
          final updated = tester.widget<TextField>(find.byType(TextField));
          expect(tester.state(find.byType(TextField)), same(inputState));
          expect(tester.state(find.byType(EditableText)), same(editableState));
          expect(updated.controller, same(input.controller));
          expect(updated.focusNode, same(input.focusNode));
          expect(updated.controller!.value, value);
          expect(updated.focusNode!.hasFocus, isTrue);
          expect(_popup, findsOneWidget);
          expect(find.text('Another long descriptive label'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets('omitted width includes the default border: multi=$multi', (
      tester,
    ) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          child: _dropdown(multi: multi, controller: controller),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      expect(tester.getSize(_field).width, 240);
      expect(tester.getSize(_popup).width, 240);
    });

    for (final direction in TextDirection.values) {
      for (final left in [30.0, 630.0]) {
        testWidgets(
          'wide popup remains visible and tappable: multi=$multi direction=$direction left=$left',
          (tester) async {
            final controller = ItemDropperController();
            addTearDown(controller.dispose);
            final changes = <List<ItemDropperItem<String>>>[];
            await tester.pumpWidget(
              _host(
                left: left,
                direction: direction,
                parentWidth: 140,
                child: _dropdown(
                  multi: multi,
                  controller: controller,
                  width: 140,
                  popupWidth: 370,
                  onChanged: changes.add,
                ),
              ),
            );
            controller.open();
            await tester.pumpAndSettle();
            final popup = tester.getRect(
              find
                  .descendant(of: _popup, matching: find.byType(Material))
                  .first,
            );
            final field = tester.getRect(_field);
            expect(popup.width, 370);
            expect(popup.left, greaterThanOrEqualTo(20));
            expect(popup.right, lessThanOrEqualTo(780));
            final x = popup.left < field.left
                ? popup.left + 8
                : popup.right - 8;
            final point = Offset(x, popup.top + 10);
            expect(field.contains(point), isFalse);
            await tester.tapAt(point);
            await tester.pumpAndSettle();
            expect(changes, [
              [_items.first],
            ]);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'oversized and informational popups use the requested width: multi=$multi',
      (tester) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        final search = ItemDropperSearch<String>(
          load: (_) async => throw StateError('offline'),
        );
        await tester.pumpWidget(
          _host(
            child: _dropdown(
              multi: multi,
              controller: controller,
              popupWidth: 2000,
              search: search,
            ),
          ),
        );
        controller.open();
        await tester.pump();
        expect(
          find.text(ItemDropperLocalizations.english.searchLoading),
          findsOneWidget,
        );
        expect(tester.getSize(_popup).width, 760);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
        expect(
          find.text(ItemDropperLocalizations.english.searchError),
          findsOneWidget,
        );
        expect(tester.getSize(_popup).width, 760);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('multi max-selected info popup accepts a wider width', (
    tester,
  ) async {
    final controller = ItemDropperController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _host(
        child: _dropdown(
          multi: true,
          controller: controller,
          popupWidth: 420,
          atMax: true,
        ),
      ),
    );
    controller.open();
    await tester.pumpAndSettle();
    expect(tester.getSize(_popup).width, 420);
  });

  testWidgets(
    'responsive multi-select wraps a long selected chip without overflow',
    (tester) async {
      var width = 180.0;
      late StateSetter rebuild;
      final child = MultiItemDropper<String>(
        key: const ValueKey('dropdown'),
        items: _items,
        selectedItems: [_items.first],
        onChanged: (_) {},
      );
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return _host(parentWidth: width, child: child);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(_field).width, 180);
      final narrowHeight = tester.getSize(_field).height;
      expect(narrowHeight, greaterThan(40));
      rebuild(() => width = 360);
      await tester.pumpAndSettle();
      expect(tester.getSize(_field).width, 360);
      expect(tester.getSize(_field).height, lessThan(narrowHeight));
      expect(tester.takeException(), isNull);
    },
  );
}
