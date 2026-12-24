import 'package:material_ui/material_ui.dart';

/// Shared stateless card chrome; no demo data or selection lives here.
class DropdownDemoSection extends StatelessWidget {
  const DropdownDemoSection({
    super.key,
    required this.title,
    required this.description,
    required this.dropdown,
    this.selectedValue,
    this.multi = false,
  });
  final String title;
  final String description;
  final Widget dropdown;
  final String? selectedValue;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final palette = multi ? Colors.blue : Colors.green;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          dropdown,
          if (selectedValue != null &&
              (!multi || selectedValue!.isNotEmpty)) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: palette.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: palette.shade200),
              ),
              child: Text(
                'Selected: $selectedValue',
                style: TextStyle(fontSize: 12, color: palette.shade800),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
