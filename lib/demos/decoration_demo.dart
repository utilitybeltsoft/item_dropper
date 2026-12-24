import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';
import 'demo_data.dart';
import 'demo_section.dart';
import '../option_picker.dart';

class DecorationDemo extends StatefulWidget {
  const DecorationDemo({super.key});
  @override
  State<DecorationDemo> createState() => _DecorationDemoState();
}

class _DecorationDemoState extends State<DecorationDemo> {
  List<ItemDropperItem<String>> selectedDecorationTestItems = [];
  // Field decoration properties
  Color fieldBorderColor = Colors.grey;
  double fieldBorderWidth = 1.0;
  double fieldBorderRadius = 8.0;
  Color fieldBackgroundColor = Colors.white;

  // Chip decoration properties
  Color chipBackgroundColor = Colors.blue;
  Color chipTextColor = Colors.white;
  double chipBorderRadius = 4.0;

  // Font family properties
  String fieldFontFamily = 'Default';
  String itemFontFamily = 'Default';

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
              color: Theme.of(
                context,
              ).colorScheme.shadow.withValues(alpha: 0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Decoration Controls',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Field Border Color
            const Text(
              'Field Border Color:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OptionPicker<Color>(
              key: const ValueKey('fieldBorderColorPicker'),
              options: [
                Colors.grey,
                Colors.blue,
                Colors.green,
                Colors.red,
                Colors.orange,
              ],
              value: fieldBorderColor,
              onChanged: (color) => setState(() => fieldBorderColor = color),
              optionBuilder: _buildColorOption,
            ),
            const SizedBox(height: 16),

            // Field Border Width
            const Text(
              'Field Border Width:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: fieldBorderWidth,
                    min: 0,
                    max: 5,
                    divisions: 10,
                    label: fieldBorderWidth.toStringAsFixed(1),
                    onChanged: (value) {
                      setState(() => fieldBorderWidth = value);
                    },
                  ),
                ),
                Text('${fieldBorderWidth.toStringAsFixed(1)}px'),
              ],
            ),
            const SizedBox(height: 16),

            // Field Border Radius
            const Text(
              'Field Border Radius:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: fieldBorderRadius,
                    min: 0,
                    max: 20,
                    divisions: 20,
                    label: fieldBorderRadius.toStringAsFixed(0),
                    onChanged: (value) {
                      setState(() => fieldBorderRadius = value);
                    },
                  ),
                ),
                Text('${fieldBorderRadius.toStringAsFixed(0)}px'),
              ],
            ),
            const SizedBox(height: 16),

            // Field Background Color
            const Text(
              'Field Background:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OptionPicker<Color>(
              key: const ValueKey('fieldBackgroundColorPicker'),
              options: [
                Colors.white,
                Colors.grey.shade100,
                Colors.blue.shade50,
                Colors.green.shade50,
                Colors.amber.shade50,
              ],
              value: fieldBackgroundColor,
              onChanged: (color) =>
                  setState(() => fieldBackgroundColor = color),
              optionBuilder: _buildColorOption,
            ),
            const SizedBox(height: 16),

            const Divider(),
            const SizedBox(height: 16),

            // Chip Background Color
            const Text(
              'Chip Background:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OptionPicker<Color>(
              key: const ValueKey('chipBackgroundColorPicker'),
              options: [
                Colors.blue,
                Colors.green,
                Colors.purple,
                Colors.orange,
                Colors.teal,
              ],
              value: chipBackgroundColor,
              onChanged: (color) => setState(() => chipBackgroundColor = color),
              optionBuilder: _buildColorOption,
            ),
            const SizedBox(height: 16),

            // Chip Text Color
            const Text(
              'Chip Text Color:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OptionPicker<Color>(
              key: const ValueKey('chipTextColorPicker'),
              options: [
                Colors.white,
                Colors.black,
                Colors.blue.shade900,
                Colors.green.shade900,
              ],
              value: chipTextColor,
              onChanged: (color) => setState(() => chipTextColor = color),
              optionBuilder: _buildColorOption,
            ),
            const SizedBox(height: 16),

            // Chip Border Radius
            const Text(
              'Chip Border Radius:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: chipBorderRadius,
                    min: 0,
                    max: 20,
                    divisions: 20,
                    label: chipBorderRadius.toStringAsFixed(0),
                    onChanged: (value) {
                      setState(() => chipBorderRadius = value);
                    },
                  ),
                ),
                Text('${chipBorderRadius.toStringAsFixed(0)}px'),
              ],
            ),
            const SizedBox(height: 16),

            const Divider(),
            const SizedBox(height: 16),

            // Field/Chip Font Family
            const Text(
              'Field/Chip Font:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OptionPicker<String>(
              key: const ValueKey('fieldFontFamilyPicker'),
              options: ['Default', 'Courier', 'Times'],
              value: fieldFontFamily,
              onChanged: (font) => setState(() => fieldFontFamily = font),
              optionBuilder: _buildFontOption,
            ),
            const SizedBox(height: 16),

            // Item Font Family
            const Text(
              'Item Font:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OptionPicker<String>(
              key: const ValueKey('itemFontFamilyPicker'),
              options: ['Default', 'Courier', 'Times'],
              value: itemFontFamily,
              onChanged: (font) => setState(() => itemFontFamily = font),
              optionBuilder: _buildFontOption,
            ),
          ],
        ),
      ),

      const SizedBox(height: 32),

      // Dropdown 14: Decoration testing
      DropdownDemoSection(
        multi: true,
        title: '14. Decoration Testing (10 items)',
        description:
            'Multi-select with customizable field and chip decorations. Use controls above.',
        selectedValue: selectedDecorationTestItems
            .map((e) => e.label)
            .join(', '),
        dropdown: MultiItemDropper<String>(
          items: DemoData.decorationTestItems,
          selectedItems: selectedDecorationTestItems,
          isSelectionControlled: true,
          onChanged: (items) {
            setState(() {
              selectedDecorationTestItems = items;
            });
          },
          hintText: 'Select items...',
          sizing: ItemDropperSizing(width: 500, maxDropdownHeight: 250),
          selectedChipDecoration: BoxDecoration(
            color: chipBackgroundColor,
            borderRadius: BorderRadius.circular(chipBorderRadius),
          ),
          style: ItemDropperStyle(
            fieldDecoration: BoxDecoration(
              color: fieldBackgroundColor,
              border: Border.all(
                color: fieldBorderColor,
                width: fieldBorderWidth,
              ),
              borderRadius: BorderRadius.circular(fieldBorderRadius),
            ),
            fieldTextStyle: TextStyle(
              color: chipTextColor,
              fontFamily: fieldFontFamily == 'Default' ? null : fieldFontFamily,
            ),
            popupTextStyle: TextStyle(
              // Omitted font size follows the field.
              fontFamily: itemFontFamily == 'Default' ? null : itemFontFamily,
            ),
          ),
        ),
      ),
    ],
  );
  Widget _buildColorOption(Color color, bool isSelected) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(
          color: isSelected ? Colors.black : Colors.grey.shade400,
          width: isSelected ? 3 : 1,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _buildFontOption(String fontName, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? Colors.blue : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isSelected ? Colors.blue.shade700 : Colors.grey.shade400,
          width: 1,
        ),
      ),
      child: Text(
        fontName,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontFamily: fontName == 'Default' ? null : fontName,
        ),
      ),
    );
  }
}
