import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';
import 'demo_data.dart';
import 'demo_section.dart';

class DeleteItemsDemo extends StatefulWidget {
  const DeleteItemsDemo({super.key});
  @override
  State<DeleteItemsDemo> createState() => _DeleteItemsDemoState();
}

class _DeleteItemsDemoState extends State<DeleteItemsDemo> {
  static const deletableDemoBaseItems = DemoData.deletableDemoBaseItems;
  List<ItemDropperItem<String>> deletableDemoItems = List.of(
    deletableDemoBaseItems,
  );
  List<ItemDropperItem<String>> selectedDeletableDemoItems = [];
  @override
  Widget build(BuildContext context) => DropdownDemoSection(
    multi: true,
    title: '11. Deletable Items (Multi-Select)',
    description:
        'Right-click (desktop/web) or long-press (mobile) items with a trash icon to delete them.',
    selectedValue: selectedDeletableDemoItems.map((e) => e.label).join(', '),
    dropdown: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MultiItemDropper<String>(
          items: deletableDemoItems,
          selectedItems: selectedDeletableDemoItems,
          isSelectionControlled: true,
          onChanged: (items) {
            setState(() {
              selectedDeletableDemoItems = items;
            });
          },
          hintText: 'Select items (right-click/long-press to delete)...',
          onDeleteItem: (item) {
            setState(() {
              deletableDemoItems = deletableDemoItems
                  .where((i) => i.value != item.value)
                  .toList();
              selectedDeletableDemoItems = selectedDeletableDemoItems
                  .where((i) => i.value != item.value)
                  .toList();
            });
          },
          sizing: ItemDropperSizing(width: 500, maxDropdownHeight: 250),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              setState(() {
                deletableDemoItems = List.from(deletableDemoBaseItems);
                selectedDeletableDemoItems = [];
              });
            },
            child: const Text('Refill items'),
          ),
        ),
      ],
    ),
  );
}
