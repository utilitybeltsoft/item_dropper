import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';

/// Interactive preview of field and popup sizing for both selection modes.
class SizingDemo extends StatefulWidget {
  const SizingDemo({super.key});

  @override
  State<SizingDemo> createState() => _SizingDemoState();
}

class _SizingDemoState extends State<SizingDemo> {
  final _previewBoundsKey = GlobalKey();
  String _dimensions = '';

  @override
  void initState() {
    super.initState();
    _measurePreview();
  }

  void _measurePreview() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final size = _previewBoundsKey.currentContext?.size;
      if (size == null) return;
      final text =
          'Measured field: ${size.width.toStringAsFixed(1)} × '
          '${size.height.toStringAsFixed(1)}';
      if (text != _dimensions) setState(() => _dimensions = text);
    });
  }

  bool multi = false;
  bool customPopupWidth = false;
  double fontSize = 14;
  double baseContentHeight = 48;
  double fieldWidth = 300;
  double popupWidth = 420;
  List<ItemDropperItem<String>> selectedItems = [];
  ItemDropperItem<String>? selected;

  void _resetSizing() => setState(() {
    customPopupWidth = false;
    fontSize = 14;
    baseContentHeight = 48;
    fieldWidth = 300;
    popupWidth = 420;
  });

  Widget control(
    String label,
    double value,
    double max,
    ValueChanged<double> onChanged, {
    double min = 0,
    int? divisions,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 180,
          child: Text('$label: ${value.toStringAsFixed(1)}'),
        ),
        Expanded(
          child: Slider(
            label: label,
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: (value) => setState(() => onChanged(value)),
          ),
        ),
      ],
    );
  }

  Widget _buildPreview() {
    const items = [
      ItemDropperItem(value: 'apple', label: 'Apple'),
      ItemDropperItem(value: 'banana', label: 'Banana'),
      ItemDropperItem(value: 'cherry', label: 'Cherry'),
      ItemDropperItem(
        value: 'long-label',
        label: 'A longer label to compare popup and field widths',
      ),
    ];
    final textStyle = TextStyle(fontSize: fontSize);
    final style = ItemDropperStyle(
      fieldTextStyle: textStyle,
      popupTextStyle: textStyle,
    );
    final sizing = ItemDropperSizing(
      width: fieldWidth,
      baseContentHeight: baseContentHeight,
      popupWidth: customPopupWidth ? popupWidth : null,
    );
    if (multi) {
      return MultiItemDropper<String>(
        key: const ValueKey('sizingPreview'),
        items: items,
        selectedItems: selectedItems,
        isSelectionControlled: true,
        onChanged: (items) => setState(() => selectedItems = items),
        hintText: 'Choose fruits',
        typingMode: ItemDropperTypingMode.browse,
        sizing: sizing,
        style: style,
      );
    }
    return SingleItemDropper<String>(
      key: const ValueKey('sizingPreview'),
      items: items,
      selectedItem: selected,
      isSelectionControlled: true,
      onChanged: (item) => setState(() => selected = item),
      hintText: 'Choose a fruit',
      typingMode: ItemDropperTypingMode.browse,
      sizing: sizing,
      style: style,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      alignment: Alignment.topCenter,
      title: const Text('Dropdown sizing'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Base content height applies at font size 14. Fields, chips and popup rows scale with the font.',
              ),
              const SizedBox(height: 16),
              Center(
                child: NotificationListener<SizeChangedLayoutNotification>(
                  onNotification: (_) {
                    _measurePreview();
                    return true;
                  },
                  child: SizeChangedLayoutNotifier(
                    key: _previewBoundsKey,
                    child: _buildPreview(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(_dimensions, key: const ValueKey('sizingMeasurements')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Multi-select preview'),
                value: multi,
                onChanged: (value) => setState(() => multi = value),
              ),
              control(
                'Font size',
                fontSize,
                48,
                (value) => fontSize = value,
                min: 8,
              ),
              control(
                'Base content height',
                baseContentHeight,
                48,
                (value) => baseContentHeight = value,
                min: 24,
                divisions: 24,
              ),
              control(
                'Field width',
                fieldWidth,
                420,
                (value) => fieldWidth = value,
                min: 140,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Popup width override'),
                subtitle: const Text(
                  'Give long labels more room than the field.',
                ),
                value: customPopupWidth,
                onChanged: (value) => setState(() => customPopupWidth = value!),
              ),
              if (customPopupWidth)
                control(
                  'Popup width',
                  popupWidth,
                  700,
                  (value) => popupWidth = value,
                  min: 80,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _resetSizing, child: const Text('Reset sizing')),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
