import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

void main() {
  group('ItemDropperBase', () {
    final items = [
      ItemDropperItem<String>(value: 'apple', label: 'Apple'),
      ItemDropperItem<String>(value: 'banana', label: 'Banana'),
    ];

    test('both selection modes inherit the same defaults', () {
      final droppers = <ItemDropperBase<String>>[
        SingleItemDropper<String>(items: items, onChanged: (_) {}),
        MultiItemDropper<String>(items: items, onChanged: (_) {}),
      ];
      for (final dropper in droppers) {
        // The public property is non-null for both selection modes.
        final double elevation = dropper.style.elevation;
        expect(elevation, 4);
        expect(dropper.sizing.width, isNull);
        expect(dropper.sizing.baseContentHeight, 48);
        expect(dropper.sizing.maxDropdownHeight, 200);
        expect(dropper.enabled, isTrue);
        expect(dropper.sizing.itemHeight, isNull);
        expect(dropper.style.showScrollbar, isTrue);
        expect(dropper.style.scrollbarThickness, 6);
        expect(dropper.showDropdownPositionIcon, isTrue);
        expect(dropper.showClearButton, isTrue);
        expect(dropper.typingMode, ItemDropperTypingMode.automatic);
        expect(dropper.sizing.popupWidth, isNull);
      }
    });

    test('null elevation resolves to the shared default in both modes', () {
      final single = SingleItemDropper<String>(
        items: items,
        onChanged: (_) {},
        style: ItemDropperStyle(elevation: null),
      );
      final multi = MultiItemDropper<String>(
        items: items,
        onChanged: (_) {},
        style: ItemDropperStyle(elevation: null),
      );
      expect(single.style.elevation, 4);
      expect(multi.style.elevation, 4);
    });

    test('SingleItemDropper exposes shared configuration contract', () {
      final inputKey = GlobalKey();
      final localizations = ItemDropperLocalizations.english;
      final dropper = SingleItemDropper<String>(
        items: items,
        selectedItem: items.first,
        onChanged: (_) {},
        hintText: 'Pick one',
        popupItemBuilder: (_, item, isSelected) => Text(item.label),
        enabled: false,
        typingMode: ItemDropperTypingMode.typing,
        onAddItem: (_) => null,
        onDeleteItem: (_) {},
        inputKey: inputKey,
        showDropdownPositionIcon: false,
        showClearButton: false,
        localizations: localizations,
        sizing: ItemDropperSizing(
          width: 320,
          maxDropdownHeight: 240,
          itemHeight: 44,
        ),
        style: ItemDropperStyle(
          elevation: 6,
          showScrollbar: false,
          scrollbarThickness: 3,
          fieldTextStyle: const TextStyle(fontSize: 16),
          popupTextStyle: const TextStyle(fontSize: 14),
          popupGroupHeaderStyle: const TextStyle(fontSize: 12),
          fieldDecoration: const BoxDecoration(color: Colors.white),
        ),
      );

      expect(dropper, isA<ItemDropperBase<String>>());

      final ItemDropperBase<String> base = dropper;
      expect(base.items, same(items));
      expect(base.hintText, 'Pick one');
      expect(base.sizing.width, 320);
      expect(base.enabled, isFalse);
      expect(base.inputKey, same(inputKey));
      expect(base.sizing.maxDropdownHeight, 240);
      expect(base.style.elevation, 6);
      expect(base.style.showScrollbar, isFalse);
      expect(base.style.scrollbarThickness, 3);
      expect(base.sizing.itemHeight, 44);
      expect(base.showDropdownPositionIcon, isFalse);
      expect(base.showClearButton, isFalse);
      expect(base.localizations, same(localizations));
    });

    test('MultiItemDropper exposes shared configuration contract', () {
      final inputKey = GlobalKey<State<StatefulWidget>>();
      final localizations = ItemDropperLocalizations.english;
      final dropper = MultiItemDropper<String>(
        items: items,
        selectedItems: [items.first],
        onChanged: (_) {},
        popupItemBuilder: (_, item, isSelected) => Text(item.label),
        enabled: false,
        hintText: 'Pick many',
        maxSelected: 2,
        selectedChipDecoration: const BoxDecoration(color: Colors.blue),
        onAddItem: (_) => null,
        onDeleteItem: (_) {},
        inputKey: inputKey,
        showDropdownPositionIcon: false,
        showClearButton: false,
        localizations: localizations,
        sizing: ItemDropperSizing(
          width: 360,
          maxDropdownHeight: 260,
          itemHeight: 48,
        ),
        style: ItemDropperStyle(
          showScrollbar: false,
          scrollbarThickness: 4,
          popupTextStyle: const TextStyle(fontSize: 14),
          popupGroupHeaderStyle: const TextStyle(fontSize: 12),
          fieldTextStyle: const TextStyle(fontSize: 16),
          fieldDecoration: const BoxDecoration(color: Colors.white),
          elevation: 7,
        ),
      );

      expect(dropper, isA<ItemDropperBase<String>>());

      final ItemDropperBase<String> base = dropper;
      expect(base.items, same(items));
      expect(base.hintText, 'Pick many');
      expect(base.sizing.width, 360);
      expect(
        dropper.selectedChipDecoration,
        const BoxDecoration(color: Colors.blue),
      );
      expect(base.enabled, isFalse);
      expect(base.inputKey, same(inputKey));
      expect(base.sizing.maxDropdownHeight, 260);
      expect(base.style.elevation, 7);
      expect(base.style.showScrollbar, isFalse);
      expect(base.style.scrollbarThickness, 4);
      expect(base.sizing.itemHeight, 48);
      expect(base.showDropdownPositionIcon, isFalse);
      expect(base.showClearButton, isFalse);
      expect(base.localizations, same(localizations));
    });
  });
}
