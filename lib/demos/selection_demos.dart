import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';
import 'demo_data.dart';
import 'demo_section.dart';

/// A single demo's selection, isolated from its siblings and page layout.
class SelectionDemo<T> extends StatefulWidget {
  const SelectionDemo({
    super.key,
    required this.initialValue,
    required this.builder,
  });
  final T initialValue;
  final Widget Function(
    BuildContext context,
    T value,
    ValueChanged<T> onChanged,
  )
  builder;
  @override
  State<SelectionDemo<T>> createState() => _SelectionDemoState<T>();
}

class _SelectionDemoState<T> extends State<SelectionDemo<T>> {
  late T _value = widget.initialValue;
  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _value,
    (value) => setState(() => _value = value),
  );
}

Widget fruitDemo() => SelectionDemo<ItemDropperItem<String>?>(
  key: const ValueKey('demo1'),
  initialValue: null,
  builder: (context, selectedFruit, updateSelection) => DropdownDemoSection(
    title: '1. Fruits (8 items)',
    description: 'Small list for basic functionality testing',
    selectedValue: selectedFruit?.label,
    dropdown: SingleItemDropper<String>(
      items: DemoData.fruits,
      selectedItem: selectedFruit,
      isSelectionControlled: true,
      onChanged: updateSelection,
      hintText: 'Select a fruit...',
      typingMode: ItemDropperTypingMode.typing,
      sizing: ItemDropperSizing(width: 300),
    ),
  ),
);

Widget numberDemo() => SelectionDemo<ItemDropperItem<int>?>(
  key: const ValueKey('demo2'),
  initialValue: null,
  builder: (context, selectedNumber, updateSelection) => DropdownDemoSection(
    title: '2. Numbers (50 items)',
    description: 'Medium-sized list with numeric values',
    selectedValue: selectedNumber?.label,
    dropdown: SingleItemDropper<int>(
      items: DemoData.numbers,
      selectedItem: selectedNumber,
      isSelectionControlled: true,
      onChanged: updateSelection,
      hintText: 'Select a number...',
      typingMode: ItemDropperTypingMode.typing,
      sizing: ItemDropperSizing(width: 300),
    ),
  ),
);

Widget countryDemo() => SelectionDemo<ItemDropperItem<String>?>(
  key: const ValueKey('demo3'),
  initialValue: null,
  builder: (context, selectedCountry, updateSelection) => DropdownDemoSection(
    title: '3. Countries (15 items)',
    description: 'Test with real-world data',
    selectedValue: selectedCountry?.label,
    dropdown: SingleItemDropper<String>(
      items: DemoData.countries,
      selectedItem: selectedCountry,
      isSelectionControlled: true,
      onChanged: updateSelection,
      hintText: 'Select a country...',
      typingMode: ItemDropperTypingMode.typing,
      sizing: ItemDropperSizing(width: 300, maxDropdownHeight: 250),
    ),
  ),
);

Widget largeListDemo() => SelectionDemo<ItemDropperItem<int>?>(
  key: const ValueKey('demo4'),
  initialValue: null,
  builder: (context, selectedLargeItem, updateSelection) => DropdownDemoSection(
    title: '4. Large Dataset (5000 items) - Performance Test',
    description: 'Stress test with large list and search functionality',
    selectedValue: selectedLargeItem?.label,
    dropdown: SingleItemDropper<int>(
      items: DemoData.largeItemsList,
      selectedItem: selectedLargeItem,
      isSelectionControlled: true,
      onChanged: updateSelection,
      hintText: 'Search through 5000 items...',
      typingMode: ItemDropperTypingMode.typing,
      sizing: ItemDropperSizing(width: 400, maxDropdownHeight: 300),
    ),
  ),
);

Widget statesDemo() => SelectionDemo<List<ItemDropperItem<String>>>(
  key: const ValueKey('demo5'),
  initialValue: const [],
  builder: (context, selectedStates, updateSelection) => DropdownDemoSection(
    multi: true,
    title: '5. Multi-Select States (50 items)',
    description: 'Select multiple US states with chip-based display',
    selectedValue: selectedStates.map((e) => e.label).join(', '),
    dropdown: MultiItemDropper<String>(
      items: DemoData.states,
      selectedItems: selectedStates,
      isSelectionControlled: true,
      onChanged: updateSelection,
      hintText: 'Select states...',
      sizing: ItemDropperSizing(width: 500, maxDropdownHeight: 250),
    ),
  ),
);

Widget limitedSelectionDemo() => SelectionDemo<List<ItemDropperItem<String>>>(
  key: const ValueKey('demo6'),
  initialValue: const [],
  builder: (context, selectedMaxItems, updateSelection) => DropdownDemoSection(
    multi: true,
    title: '6. Multi-Select with Max (10 items, max 4)',
    description:
        'Test maxSelected functionality - can only select up to 4 items',
    selectedValue: selectedMaxItems.map((e) => e.label).join(', '),
    dropdown: MultiItemDropper<String>(
      items: DemoData.maxTestItems,
      selectedItems: selectedMaxItems,
      isSelectionControlled: true,
      onChanged: updateSelection,
      hintText: 'Select up to 4 items...',
      maxSelected: 4,
      sizing: ItemDropperSizing(width: 500, maxDropdownHeight: 250),
    ),
  ),
);

Widget groupedCitiesDemo() => SelectionDemo<ItemDropperItem<String>?>(
  key: const ValueKey('demo7'),
  initialValue: null,
  builder: (context, selectedCity, updateSelection) => DropdownDemoSection(
    title: '7. Cities by State (with Group Headers)',
    description: 'Test group headers - states are non-selectable labels',
    selectedValue: selectedCity?.label,
    dropdown: SingleItemDropper<String>(
      items: DemoData.citiesWithStates,
      selectedItem: selectedCity,
      isSelectionControlled: true,
      onChanged: updateSelection,
      hintText: 'Select a city...',
      typingMode: ItemDropperTypingMode.typing,
      sizing: ItemDropperSizing(width: 400, maxDropdownHeight: 300),
    ),
  ),
);
