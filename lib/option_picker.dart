import 'package:material_ui/material_ui.dart';

/// A row of choices with shared selection and tap handling.
class OptionPicker<T> extends StatelessWidget {
  const OptionPicker({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.optionBuilder,
  });

  final List<T> options;
  final T value;
  final ValueChanged<T> onChanged;
  final Widget Function(T option, bool isSelected) optionBuilder;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          GestureDetector(
            key: ValueKey<T>(option),
            onTap: () => onChanged(option),
            child: optionBuilder(option, option == value),
          ),
      ],
    );
  }
}
