import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';

import 'demo_data.dart';
import 'demo_section.dart';

class AddSingleDemo extends StatefulWidget {
  const AddSingleDemo({super.key});
  @override
  State<AddSingleDemo> createState() => _AddSingleDemoState();
}

class _AddSingleDemoState extends State<AddSingleDemo> {
  List<ItemDropperItem<String>> addEnabledItems = List.of(
    DemoData.addEnabledItems,
  );
  ItemDropperItem<String>? selectedAddItem;
  @override
  Widget build(BuildContext context) => DropdownDemoSection(
    title: '8. Add-Enabled Dropdown (Single Select)',
    description:
        'Type a new item name to add it to the list and auto-select it',
    selectedValue: selectedAddItem?.label,
    dropdown: SingleItemDropper<String>(
      items: addEnabledItems,
      selectedItem: selectedAddItem,
      isSelectionControlled: true,
      onChanged: (item) {
        setState(() {
          selectedAddItem = item;
        });
      },
      hintText: 'Select or type to add...',
      typingMode: ItemDropperTypingMode.typing,
      onAddItem: (String searchText) {
        // Create a new item and add it to the list
        final newItem = ItemDropperItem<String>(
          value: searchText.toLowerCase().replaceAll(' ', '_'),
          label: searchText,
        );
        setState(() {
          addEnabledItems = [...addEnabledItems, newItem];
          selectedAddItem = newItem;
        });
        return newItem;
      },
      sizing: ItemDropperSizing(width: 400, maxDropdownHeight: 300),
    ),
  );
}

class AddMultiDemo extends StatefulWidget {
  const AddMultiDemo({super.key});
  @override
  State<AddMultiDemo> createState() => _AddMultiDemoState();
}

class _AddMultiDemoState extends State<AddMultiDemo> {
  static final _fruitSearch = ItemDropperSearch<String>(
    compare: (a, b, _) =>
        a.label.toLowerCase().compareTo(b.label.toLowerCase()),
  );

  List<ItemDropperItem<String>> fruitsWithAdd = List.of(DemoData.fruits);
  List<ItemDropperItem<String>> selectedFruitsWithAdd = [];
  @override
  Widget build(BuildContext context) => DropdownDemoSection(
    multi: true,
    title: '9. Add-Enabled Multi-Select',
    description:
        'Type a new item name to add it to the list and auto-select it',
    selectedValue: selectedFruitsWithAdd.map((e) => e.label).join(', '),
    dropdown: MultiItemDropper<String>(
      items: fruitsWithAdd,
      search: _fruitSearch,
      selectedItems: selectedFruitsWithAdd,
      isSelectionControlled: true,
      onChanged: (items) {
        setState(() {
          selectedFruitsWithAdd = items;
        });
      },
      hintText: 'Select fruits or type to add...',
      onAddItem: (String searchText) {
        // Create a new item and add it to the fruitsWithAdd list
        final newItem = ItemDropperItem<String>(
          value: searchText.toLowerCase().replaceAll(' ', '_'),
          label: searchText,
        );
        setState(() {
          fruitsWithAdd = [...fruitsWithAdd, newItem];
          selectedFruitsWithAdd = [...selectedFruitsWithAdd, newItem];
        });
        return newItem;
      },
      sizing: ItemDropperSizing(width: 500, maxDropdownHeight: 250),
    ),
  );
}
