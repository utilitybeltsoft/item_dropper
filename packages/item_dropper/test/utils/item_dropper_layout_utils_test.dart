import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/item_dropper_item.dart';
import 'package:item_dropper/src/common/item_dropper_popup_configuration.dart';
import 'package:item_dropper/src/utils/item_dropper_layout_utils.dart';

void main() {
  testWidgets('row sizing uses only row styles and the visible items', (
    tester,
  ) async {
    ItemDropperRowStyle style({bool custom = false, double? height}) =>
        ItemDropperRowStyle(
          itemHeight: height,
          fieldTextStyle: const TextStyle(fontSize: 14),
          popupTextStyle: null,
          popupGroupHeaderStyle: null,
          borderInsets: const EdgeInsetsDirectional.only(top: 3, bottom: 4),
          hasCustomBuilder: custom,
          highlightMatches: true,
          foldDiacritics: true,
          matchHighlightStyle: const TextStyle(fontSize: 42),
        );
    final heights = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            double measure(ItemDropperRowStyle rows, String query) =>
                ItemDropperLayoutUtils.configuredItemHeight(
                  context: context,
                  style: rows,
                  items: const [ItemDropperItem(value: 'c', label: 'Café')],
                  searchText: query,
                );
            heights.addAll([
              measure(style(), ''),
              measure(style(), 'cafe'),
              measure(style(), 'no match'),
              measure(style(custom: true), 'cafe'),
              measure(style(height: 32), 'cafe'),
            ]);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(heights[0], 55);
    expect(heights[1], greaterThan(heights[0]));
    expect(heights[2], heights[0]);
    expect(heights[3], heights[0]);
    expect(heights[4], 32);
  });

  group('ItemDropperLayoutUtils.calculateEffectiveItemHeight', () {
    test('uses explicit item height when provided', () {
      expect(
        ItemDropperLayoutUtils.calculateEffectiveItemHeight(
          itemHeight: 42,
          fieldHeight: 70,
          popupTextStyle: const TextStyle(fontSize: 18, height: 2),
        ),
        42,
      );
    });

    test(
      'calculates height from popup text style font size and line height',
      () {
        expect(
          ItemDropperLayoutUtils.calculateEffectiveItemHeight(
            itemHeight: null,
            popupTextStyle: const TextStyle(fontSize: 20, height: 1.5),
          ),
          closeTo(48 * 20 / 14 + 2, .01),
        );
      },
    );

    test('retains an explicit custom field height, including short fields', () {
      for (final height in [32.0, 58.0, 90.0]) {
        expect(
          ItemDropperLayoutUtils.calculateEffectiveItemHeight(
            itemHeight: null,
            popupTextStyle: const TextStyle(fontSize: 30),
            fieldHeight: height,
          ),
          height,
        );
      }
    });

    test('ignores a field size that is not yet usable', () {
      for (final height in [0.0, -1.0, double.infinity, double.nan]) {
        expect(
          ItemDropperLayoutUtils.calculateEffectiveItemHeight(
            itemHeight: null,
            popupTextStyle: null,
            fieldHeight: height,
          ),
          50,
        );
      }
    });

    test('uses shared dropdown defaults when popup style is null', () {
      expect(
        ItemDropperLayoutUtils.calculateEffectiveItemHeight(
          itemHeight: null,
          popupTextStyle: null,
        ),
        50,
      );
    });

    test('falls back to default font size when style omits it', () {
      expect(
        ItemDropperLayoutUtils.calculateEffectiveItemHeight(
          itemHeight: null,
          popupTextStyle: const TextStyle(height: 2),
        ),
        50,
      );
    });
  });
}
