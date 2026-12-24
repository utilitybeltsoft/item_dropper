import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_constants.dart';

import 'support/material_tooltip_finder.dart';

const _items = [
  ItemDropperItem(value: 'a', label: 'Apple'),
  ItemDropperItem(value: 'b', label: 'Banana'),
  ItemDropperItem(value: 'c', label: 'Cherry'),
];

Widget _host(Widget child, TextDirection direction) => MaterialApp(
  home: Directionality(
    textDirection: direction,
    child: Scaffold(body: child),
  ),
);

void main() {
  for (final multi in [false, true]) {
    for (final custom in [false, true]) {
      testWidgets(
        'popup labels follow direction: multi=$multi custom=$custom',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          var direction = TextDirection.ltr;
          late StateSetter rebuild;
          const items = <ItemDropperRow<String>>[
            ItemDropperGroupHeader(label: 'Group'),
            ..._items,
          ];
          Widget builder(
            BuildContext context,
            ItemDropperItem<String> item,
            bool selected,
          ) => Text(item.label);
          await tester.pumpWidget(
            MaterialApp(
              home: StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  return Directionality(
                    textDirection: direction,
                    child: Scaffold(
                      body: multi
                          ? MultiItemDropper<String>(
                              items: items,
                              controller: controller,
                              popupItemBuilder: custom ? builder : null,
                              popupGroupHeaderBuilder: custom
                                  ? (context, header) => Text(header.label)
                                  : null,
                              onChanged: (_) {},
                              sizing: ItemDropperSizing(width: 300),
                            )
                          : SingleItemDropper<String>(
                              items: items,
                              controller: controller,
                              popupItemBuilder: custom ? builder : null,
                              popupGroupHeaderBuilder: custom
                                  ? (context, header) => Text(header.label)
                                  : null,
                              onChanged: (_) {},
                              sizing: ItemDropperSizing(width: 300),
                            ),
                    ),
                  );
                },
              ),
            ),
          );
          controller.open();
          await tester.pumpAndSettle();
          for (final current in [TextDirection.ltr, TextDirection.rtl]) {
            rebuild(() => direction = current);
            await tester.pumpAndSettle();
            final popup = tester.getRect(
              find
                  .descendant(
                    of: find.byType(CompositedTransformFollower),
                    matching: find.byType(Material),
                  )
                  .first,
            );
            for (final label in ['Group', 'Apple']) {
              final paragraph = tester.renderObject<RenderParagraph>(
                find.text(label),
              );
              final textBox = paragraph
                  .getBoxesForSelection(
                    TextSelection(baseOffset: 0, extentOffset: label.length),
                  )
                  .single
                  .toRect();
              final glyphs = Rect.fromPoints(
                paragraph.localToGlobal(textBox.topLeft),
                paragraph.localToGlobal(textBox.bottomRight),
              );
              final padding = custom
                  ? 0
                  : ItemDropperConstants.kDropdownItemHorizontalPadding;
              expect(
                current == TextDirection.ltr ? glyphs.left : glyphs.right,
                closeTo(
                  current == TextDirection.ltr
                      ? popup.left + padding
                      : popup.right - padding,
                  1.0, // Allow glyph side bearings and fractional font metrics.
                ),
              );
            }
          }
          await tester.tap(find.text('Apple'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final direction in TextDirection.values) {
    for (final multi in [false, true]) {
      testWidgets('field exposes popup state: $direction multi=$multi', (
        tester,
      ) async {
        final controller = ItemDropperController();
        addTearDown(controller.dispose);
        late StateSetter rebuild;
        var enabled = true;
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (_, setState) {
                rebuild = setState;
                return multi
                    ? MultiItemDropper<String>(
                        items: _items,
                        controller: controller,
                        enabled: enabled,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 300),
                      )
                    : SingleItemDropper<String>(
                        items: _items,
                        controller: controller,
                        enabled: enabled,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 300),
                      );
              },
            ),
            direction,
          ),
        );
        final field = find.bySemanticsLabel(
          multi ? 'Search and add items' : 'Search dropdown',
        );
        void expanded(bool value) => expect(
          tester.getSemantics(field),
          isSemantics(hasExpandedState: true, isExpanded: value),
        );
        expanded(false);
        controller.open();
        await tester.pumpAndSettle();
        expanded(true);
        await tester.tap(find.byIcon(Icons.arrow_drop_up));
        await tester.pumpAndSettle();
        expanded(false);
        await tester.tap(find.byIcon(Icons.arrow_drop_down));
        await tester.pumpAndSettle();
        expanded(true);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expanded(false);
        controller.open();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apple').last);
        await tester.pumpAndSettle();
        expanded(multi); // Multi stays open to choose additional items.
        controller.open();
        await tester.pumpAndSettle();
        rebuild(() => enabled = false);
        await tester.pumpAndSettle();
        expanded(false);
        expect(tester.takeException(), isNull);
      });
    }

    for (final localized in [false, true]) {
      testWidgets(
        'chip has an independent remove action: $direction localized=$localized',
        (tester) async {
          final loc = localized
              ? const ItemDropperLocalizations(
                  removeChipButtonLabel: 'הסר {label}',
                )
              : ItemDropperLocalizations.english;
          var selected = _items.take(2).toList();
          var changes = 0;
          var enabled = true;
          late StateSetter rebuild;
          await tester.pumpWidget(
            _host(
              StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  return MultiItemDropper<String>(
                    items: _items,
                    selectedItems: selected,
                    enabled: enabled,
                    localizations: loc,
                    onChanged: (items) => setState(() {
                      selected = List.of(items);
                      changes++;
                    }),
                    sizing: ItemDropperSizing(width: 400),
                  );
                },
              ),
              direction,
            ),
          );
          final chip = find.bySemanticsLabel('Apple, selected');
          expect(chip, findsOneWidget);
          final removeCenter = tester.getCenter(
            byMaterialTooltip(loc.formatRemoveChipButtonLabel('Apple')),
          );
          final labelCenter = tester.getCenter(find.text('Apple'));
          expect(
            removeCenter.dx,
            direction == TextDirection.rtl
                ? lessThan(labelCenter.dx)
                : greaterThan(labelCenter.dx),
          );
          final chipNode = tester.getSemantics(chip);
          chipNode.owner!.performAction(chipNode.id, SemanticsAction.tap);
          await tester.pumpAndSettle();
          // Focusing a chip must not invoke its remove action.
          expect(changes, 0);
          final remove = find.bySemanticsLabel(
            loc.formatRemoveChipButtonLabel('Apple'),
          );
          expect(remove, findsOneWidget);
          final node = tester.getSemantics(remove);
          expect(node, isSemantics(isButton: true, hasTapAction: true));
          expect(node.id, isNot(tester.getSemantics(chip).id));
          node.owner!.performAction(node.id, SemanticsAction.tap);
          await tester.pumpAndSettle();
          expect(changes, 1);
          expect(selected, [_items[1]]);
          expect(find.bySemanticsLabel('Apple, selected'), findsNothing);
          expect(
            byMaterialTooltip(loc.formatRemoveChipButtonLabel('Banana')),
            findsOneWidget,
          );
          rebuild(() => enabled = false);
          await tester.pumpAndSettle();
          expect(
            find.bySemanticsLabel(loc.formatRemoveChipButtonLabel('Banana')),
            findsNothing,
          );
          expect(
            tester.getSemantics(find.bySemanticsLabel('Banana, selected')),
            isSemantics(hasTapAction: false, isEnabled: false),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('chip arrows follow direction: $direction', (tester) async {
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(
          MultiItemDropper<String>(
            items: _items,
            selectedItems: _items,
            controller: controller,
            onChanged: (_) {},
            sizing: ItemDropperSizing(width: 500),
          ),
          direction,
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      tester.widget<TextField>(find.byType(TextField)).controller!.selection =
          const TextSelection.collapsed(offset: 0);
      final previous = direction == TextDirection.ltr
          ? LogicalKeyboardKey.arrowLeft
          : LogicalKeyboardKey.arrowRight;
      final next = direction == TextDirection.ltr
          ? LogicalKeyboardKey.arrowRight
          : LogicalKeyboardKey.arrowLeft;
      for (final label in ['Cherry', 'Banana', 'Apple']) {
        await tester.sendKeyEvent(previous);
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.bySemanticsLabel('$label, selected')),
          isSemantics(isFocused: true),
        );
      }
      await tester.sendKeyEvent(previous);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byType(TextField))
            .focusNode!
            .hasPrimaryFocus,
        isTrue,
      );
      for (final label in ['Apple', 'Banana']) {
        await tester.sendKeyEvent(next);
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.bySemanticsLabel('$label, selected')),
          isSemantics(isFocused: true),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [180.0, 500.0]) {
    for (final font in [14.0, 10.0]) {
      testWidgets(
        'chips and suffix mirror on direction changes: width=$width font=$font',
        (tester) async {
          var direction = TextDirection.ltr;
          late StateSetter rebuild;
          await tester.pumpWidget(
            MaterialApp(
              home: StatefulBuilder(
                builder: (_, setState) {
                  rebuild = setState;
                  return Directionality(
                    textDirection: direction,
                    child: Scaffold(
                      body: MultiItemDropper<String>(
                        items: _items,
                        selectedItems: _items,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: width),
                        style: ItemDropperStyle(
                          fieldTextStyle: TextStyle(fontSize: font),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();
          Rect chip(int i) => tester.getRect(
            find
                .ancestor(
                  of: find.text(_items[i].label),
                  matching: find.byType(Container),
                )
                .first,
          );
          final ltr = [for (var i = 0; i < 3; i++) chip(i)];
          final field = tester.getRect(find.byType(MultiItemDropper<String>));
          expect(
            tester.getCenter(find.byIcon(Icons.arrow_drop_down)).dx,
            greaterThan(field.center.dx),
          );
          rebuild(() => direction = TextDirection.rtl);
          await tester.pumpAndSettle();
          final rtl = [for (var i = 0; i < 3; i++) chip(i)];
          for (var i = 0; i < 3; i++) {
            expect(rtl[i].top, closeTo(ltr[i].top, 0.01));
            expect(
              rtl[i].right - field.left,
              closeTo(field.right - ltr[i].left, 0.01),
            );
          }
          if (width == 500) {
            expect(rtl.first.left, greaterThan(rtl[1].left));
          } else {
            expect(rtl.last.top, greaterThan(rtl.first.top));
          }
          expect(
            tester.getCenter(find.byIcon(Icons.arrow_drop_down)).dx,
            lessThan(field.center.dx),
          );
          final arrow = tester.getRect(find.byIcon(Icons.arrow_drop_down));
          expect(rtl.any((rect) => rect.overlaps(arrow)), isFalse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
