import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  const items = [
    ItemDropperItem<String>(value: 'a', label: 'Apple'),
    ItemDropperItem<String>(value: 'b', label: 'Banana'),
  ];
  final popupMaterial = find
      .descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.byType(Material),
      )
      .first;
  final popupScrollbar = find
      .descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.byType(Scrollbar),
      )
      .first;

  for (final multi in [false, true]) {
    for (final maximum in <double?>[null, 300]) {
      testWidgets(
        'popup height default and override: multi=$multi maximum=$maximum',
        (tester) async {
          final rows = List.generate(
            30,
            (index) => ItemDropperItem(value: index, label: 'Row $index'),
          );
          final defaults = multi
              ? MultiItemDropper<int>(
                  items: rows,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300, itemHeight: 20),
                )
              : SingleItemDropper<int>(
                  items: rows,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(width: 300, itemHeight: 20),
                );
          expect(defaults.sizing.maxDropdownHeight, 200);
          final dropdown = maximum == null
              ? defaults
              : multi
              ? MultiItemDropper<int>(
                  items: rows,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(
                    width: 300,
                    itemHeight: 20,
                    maxDropdownHeight: maximum,
                  ),
                )
              : SingleItemDropper<int>(
                  items: rows,
                  onChanged: (_) {},
                  sizing: ItemDropperSizing(
                    width: 300,
                    itemHeight: 20,
                    maxDropdownHeight: maximum,
                  ),
                );
          expect(dropdown.sizing.maxDropdownHeight, maximum ?? 200);
          await tester.pumpWidget(MaterialApp(home: Scaffold(body: dropdown)));
          await tester.tap(find.byType(TextField));
          await tester.pumpAndSettle();
          expect(tester.getSize(popupMaterial).height, maximum ?? 200);
          final list = tester.widget<ListView>(
            find.descendant(
              of: find.byType(CompositedTransformFollower),
              matching: find.byType(ListView),
            ),
          );
          expect(list.controller!.position.viewportDimension, maximum ?? 200);
          expect(list.controller!.position.maxScrollExtent, greaterThan(0));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('overlay retains default settings: multi=$multi', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: multi
                ? MultiItemDropper<String>(
                    items: items,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 300),
                  )
                : SingleItemDropper<String>(
                    items: items,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(width: 300),
                  ),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.widget<Material>(popupMaterial).elevation, 4);
      expect(tester.widget<Scrollbar>(popupScrollbar).thumbVisibility, isTrue);
      expect(tester.widget<Scrollbar>(popupScrollbar).thickness, 6);
    });

    testWidgets('overlay honors parameters and live updates: multi=$multi', (
      tester,
    ) async {
      late StateSetter rebuild;
      double? elevation = 13.0;
      var showScrollbar = false;
      var thickness = 11.0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return multi
                    ? MultiItemDropper<String>(
                        items: items,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 300),
                        style: ItemDropperStyle(
                          elevation: elevation,
                          showScrollbar: showScrollbar,
                          scrollbarThickness: thickness,
                        ),
                      )
                    : SingleItemDropper<String>(
                        items: items,
                        onChanged: (_) {},
                        sizing: ItemDropperSizing(width: 300),
                        style: ItemDropperStyle(
                          elevation: elevation,
                          showScrollbar: showScrollbar,
                          scrollbarThickness: thickness,
                        ),
                      );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(tester.widget<Material>(popupMaterial).elevation, 13);
      expect(tester.widget<Scrollbar>(popupScrollbar).thumbVisibility, isFalse);
      expect(tester.widget<Scrollbar>(popupScrollbar).thickness, 11);
      rebuild(() => elevation = null);
      await tester.pumpAndSettle();
      expect(tester.widget<Material>(popupMaterial).elevation, 4);
      rebuild(() {
        elevation = 0;
        showScrollbar = true;
        thickness = 3;
      });
      await tester.pumpAndSettle();
      expect(tester.widget<Material>(popupMaterial).elevation, 0);
      expect(tester.widget<Scrollbar>(popupScrollbar).thumbVisibility, isTrue);
      expect(tester.widget<Scrollbar>(popupScrollbar).thickness, 3);
    });
  }

  for (final atMax in [false, true]) {
    testWidgets('multi information overlay honors elevation: atMax=$atMax', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MultiItemDropper<String>(
              typingMode: ItemDropperTypingMode.typing,
              items: items,
              selectedItems: atMax ? [items.first] : [],
              maxSelected: atMax ? 1 : null,
              onChanged: (_) {},
              sizing: ItemDropperSizing(width: 300),
              style: ItemDropperStyle(elevation: 17),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TextField));
      if (!atMax) {
        await tester.enterText(find.byType(TextField), 'No match');
      }
      await tester.pumpAndSettle();
      expect(tester.widget<Material>(popupMaterial).elevation, 17);
    });
  }
}
