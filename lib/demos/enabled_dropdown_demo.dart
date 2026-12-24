import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';

import 'demo_data.dart';
import 'demo_section.dart';

class EnabledDropdownDemo extends StatefulWidget {
  const EnabledDropdownDemo({super.key});
  @override
  State<EnabledDropdownDemo> createState() => _EnabledDropdownDemoState();
}

class _EnabledDropdownDemoState extends State<EnabledDropdownDemo> {
  ItemDropperItem<String>? selectedDropdown10;
  bool dropdown10Enabled = true;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow
                  .withValues(alpha: 0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Checkbox(
              value: dropdown10Enabled,
              onChanged: (value) {
                setState(() {
                  dropdown10Enabled = value ?? true;
                });
              },
            ),
            const Expanded(
              child: Text('Enable Dropdown 10', style: TextStyle(fontSize: 14)),
            ),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // Dropdown 10
      DropdownDemoSection(
        title: '10. Test Dropdown',
        description: 'Dropdown with enable/disable checkbox',
        selectedValue: selectedDropdown10?.label,
        dropdown: SingleItemDropper<String>(
          items: DemoData.fruits,
          selectedItem: selectedDropdown10,
          isSelectionControlled: true,
          onChanged: (item) {
            setState(() {
              selectedDropdown10 = item;
            });
          },
          hintText: 'Select a fruit...',
          typingMode: ItemDropperTypingMode.typing,
          enabled: dropdown10Enabled,
          sizing: ItemDropperSizing(width: 300),
        ),
      ),
    ],
  );
}
