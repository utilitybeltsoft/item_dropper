import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';
import 'demo_data.dart';

class OptionalSearchDemo extends StatefulWidget {
  const OptionalSearchDemo({super.key});
  @override
  State<OptionalSearchDemo> createState() => _OptionalSearchDemoState();
}

class _OptionalSearchDemoState extends State<OptionalSearchDemo> {
  ItemDropperItem<String>? selectedOptionalSearchFruit;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Optional search'),
    content: SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Open the dropdown to browse without the keyboard. '
            'Tap the outlined keyboard button to type and filter. '
            'Tap the keyboard button again to finish searching.',
          ),
          const SizedBox(height: 16),
          SingleItemDropper<String>(
            items: DemoData.fruits,
            selectedItem: selectedOptionalSearchFruit,
            isSelectionControlled: true,
            typingMode: ItemDropperTypingMode.searchButton,
            hintText: 'Choose a fruit',
            onChanged: (item) => setState(() {
              selectedOptionalSearchFruit = item;
            }),
            sizing: ItemDropperSizing(width: 320),
          ),
          const SizedBox(height: 12),
          Text('Selected: ${selectedOptionalSearchFruit?.label ?? "None"}'),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Done'),
      ),
    ],
  );
}
