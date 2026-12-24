import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';
import 'demo_data.dart';
import 'demo_section.dart';
import 'dart:math' as math;

class DisabledItemsDemo extends StatefulWidget {
  const DisabledItemsDemo({super.key});
  @override
  State<DisabledItemsDemo> createState() => _DisabledItemsDemoState();
}

class _DisabledItemsDemoState extends State<DisabledItemsDemo> {
  static const disabledDemoBaseItems = DemoData.disabledDemoBaseItems;
  List<ItemDropperItem<String>> disabledDemoItems = List.of(
    disabledDemoBaseItems,
  );
  ItemDropperItem<String>? selectedDisabledDemoItem;
  @override
  Widget build(BuildContext context) => DropdownDemoSection(
    title: '12. Disabled Items (Single Select)',
    description:
        'Some items are disabled (greyed out) and cannot be selected. Use the button to randomize which items are enabled.',
    selectedValue: selectedDisabledDemoItem?.label,
    dropdown: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleItemDropper<String>(
          items: disabledDemoItems,
          selectedItem: selectedDisabledDemoItem,
          isSelectionControlled: true,
          onChanged: (item) {
            setState(() {
              selectedDisabledDemoItem = item;
            });
          },
          hintText: 'Select an enabled item...',
          typingMode: ItemDropperTypingMode.typing,
          sizing: ItemDropperSizing(width: 400),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _randomizeDisabledDemoItems,
            child: const Text('Randomize enable/disable'),
          ),
        ),
      ],
    ),
  );
  void _randomizeDisabledDemoItems() {
    final rand = math.Random();

    setState(() {
      disabledDemoItems = disabledDemoBaseItems
          .map(
            (item) => ItemDropperItem<String>(
              value: item.value,
              label: item.label,
              isDeletable: item.isDeletable,
              isEnabled: rand.nextBool(),
            ),
          )
          .toList();

      // Clear selection if the previously selected item is now disabled
      if (selectedDisabledDemoItem != null) {
        final match = disabledDemoItems.firstWhere(
          (i) => i.value == selectedDisabledDemoItem!.value,
          orElse: () =>
              ItemDropperItem<String>(value: '', label: '', isEnabled: false),
        );
        if (match.value.isEmpty || !match.isEnabled) {
          selectedDisabledDemoItem = null;
        }
      }
    });
  }
}
