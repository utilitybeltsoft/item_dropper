import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';

import 'demo_data.dart';
import 'demo_section.dart';

class TypographyDemo extends StatefulWidget {
  const TypographyDemo({super.key});
  @override
  State<TypographyDemo> createState() => _TypographyDemoState();
}

class _TypographyDemoState extends State<TypographyDemo> {
  List<ItemDropperItem<String>> selectedFontSizeTestItems = [];
  double chipFieldFontSize = 14.0;
  double itemFontSize = 14.0;
  bool overrideItemFontSize = false;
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Font Size Controls',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Adjust font sizes from 8 to 48 for chips/fields and popup items',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'At font 14, 48-pixel controls give a 50-pixel field with the normal border. '
              'Automatic field and row heights grow or shrink with their own font sizes. '
              'Chips wrap naturally. Use itemHeight to override popup row height.',
              key: const ValueKey('typographyHeightExplanation'),
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // Chip/Field Font Size Control
            Row(
              children: [
                const Expanded(child: Text('Chip/Field Font:')),
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: () {
                    setState(() {
                      chipFieldFontSize = (chipFieldFontSize - 1).clamp(
                        8.0,
                        48.0,
                      );
                    });
                  },
                ),
                Text('${chipFieldFontSize.toInt()}'),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    setState(() {
                      chipFieldFontSize = (chipFieldFontSize + 1).clamp(
                        8.0,
                        48.0,
                      );
                    });
                  },
                ),
              ],
            ),

            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  key: const ValueKey('fieldFontDefaultPreset'),
                  onPressed: () => setState(() => chipFieldFontSize = 14),
                  child: const Text('Try 14 (default)'),
                ),
                TextButton(
                  key: const ValueKey('fieldFontLargePreset'),
                  onPressed: () => setState(() => chipFieldFontSize = 48),
                  child: const Text('Try 48 (large)'),
                ),
              ],
            ),

            // Item Font Size Control
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: const ValueKey('overrideItemFontSize'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Override popup font size'),
                value: overrideItemFontSize,
                onChanged: (value) =>
                    setState(() => overrideItemFontSize = value!),
              ),
            ),
            Row(
              children: [
                const Expanded(child: Text('Item Font:')),
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: !overrideItemFontSize
                      ? null
                      : () {
                          setState(() {
                            itemFontSize = (itemFontSize - 1).clamp(8.0, 48.0);
                          });
                        },
                ),
                Text(
                  '${(overrideItemFontSize ? itemFontSize : chipFieldFontSize).toInt()}',
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: !overrideItemFontSize
                      ? null
                      : () {
                          setState(() {
                            itemFontSize = (itemFontSize + 1).clamp(8.0, 48.0);
                          });
                        },
                ),
              ],
            ),

            const SizedBox(height: 16),

            Text(
              'Current: Chip/Field = ${chipFieldFontSize.toInt()}pt, Items = ${(overrideItemFontSize ? itemFontSize : chipFieldFontSize).toInt()}pt',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),

      const SizedBox(height: 32),

      // Dropdown 13: Font size testing
      DropdownDemoSection(
        multi: true,
        title: '13. Font Size Testing (10 items)',
        description: 'Multi-select with 10 test items. Use controls above to adjust font sizes.',
        selectedValue: selectedFontSizeTestItems.map((e) => e.label).join(', '),
        dropdown: MultiItemDropper<String>(
          items: DemoData.fontSizeTestItems,
          selectedItems: selectedFontSizeTestItems,
          isSelectionControlled: true,
          onChanged: (items) {
            setState(() {
              selectedFontSizeTestItems = items;
            });
          },
          hintText: 'Select font sizes...',
          // Apply the dynamic font sizes
          sizing: ItemDropperSizing(width: 500, maxDropdownHeight: 250),
          style: ItemDropperStyle(
            fieldTextStyle: TextStyle(fontSize: chipFieldFontSize),
            popupTextStyle: overrideItemFontSize
                ? TextStyle(fontSize: itemFontSize)
                : null,
          ),
        ),
      ),
    ],
  );
}
