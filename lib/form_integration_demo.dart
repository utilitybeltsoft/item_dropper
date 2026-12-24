import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';

/// Built-in form wrappers own validation/reset; dropdowns supply their editors.
class FormIntegrationDemo extends StatefulWidget {
  const FormIntegrationDemo({super.key});

  @override
  State<FormIntegrationDemo> createState() => _FormIntegrationDemoState();
}

class _FormIntegrationDemoState extends State<FormIntegrationDemo> {
  static const items = [
    ItemDropperItem(value: 'apple', label: 'Apple'),
    ItemDropperItem(value: 'banana', label: 'Banana'),
    ItemDropperItem(value: 'cherry', label: 'Cherry'),
  ];
  final _form = GlobalKey<FormState>();
  final _single = ItemDropperController();
  final _multi = ItemDropperController();
  ItemDropperItem<String>? _savedSingle;
  List<ItemDropperItem<String>> _savedMulti = [];
  String _status = '';
  String _singleQuery = '';
  String _multiQuery = '';

  @override
  void dispose() {
    _single.dispose();
    _multi.dispose();
    super.dispose();
  }

  Widget _commands(
    String label,
    ItemDropperController controller,
    bool compact,
  ) {
    final commands = [
      ('Open', Icons.arrow_drop_down, 'Open choices', controller.open),
      ('Close', Icons.arrow_drop_up, 'Close choices', controller.close),
      ('Focus', Icons.center_focus_strong, 'Focus the field', controller.focus),
      ('Clear', Icons.clear, 'Clear selection and search', controller.clear),
    ];
    return Wrap(
      spacing: 4,
      children: [
        for (final command in commands)
          if (compact)
            IconButton(
              key: ValueKey('$label${command.$1}'),
              tooltip: command.$3,
              onPressed: command.$4,
              icon: Icon(command.$2),
            )
          else
            Tooltip(
              message: command.$3,
              child: TextButton(
                key: ValueKey('$label${command.$1}'),
                onPressed: command.$4,
                child: Text(command.$1),
              ),
            ),
      ],
    );
  }

  Widget _field(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      child,
    ],
  );

  Widget _editor({
    required String label,
    required String commandKey,
    required ItemDropperController controller,
    required bool compact,
    required Widget child,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _field(label, child)),
      const SizedBox(width: 24),
      SizedBox(
        width: compact ? 48 : 176,
        child: _commands(commandKey, controller, compact),
      ),
    ],
  );

  void _validateAndSave() {
    _single.close();
    _multi.close();
    if (_form.currentState!.validate()) {
      _form.currentState!.save();
      setState(
        () => _status =
            'Saved: ${_savedSingle!.label}; '
            '${_savedMulti.map((item) => item.label).join(', ')}',
      );
    } else {
      setState(() => _status = 'Fix validation errors.');
    }
  }

  void _resetForm() {
    _single.close();
    _multi.close();
    _form.currentState!.reset();
    setState(() {
      _status = '';
      _singleQuery = '';
      _multiQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Controllers and forms'),
    content: SizedBox(
      width: 520,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 500;
          return SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose a favorite fruit and at least two other fruits. '
                    'The controls beside each field open, close, focus or clear it. '
                    'Validate and save checks both selections; Reset form starts over.',
                  ),
                  const SizedBox(height: 20),
                  ItemDropperFormField<ItemDropperItem<String>>(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (value) =>
                        value == null ? 'Choose a favorite fruit.' : null,
                    onSaved: (value) => _savedSingle = value,
                    editorBuilder: (field) => _editor(
                      label: 'Favorite fruit',
                      commandKey: 'single',
                      controller: _single,
                      compact: compact,
                      child: SingleItemDropper<String>(
                        items: items,
                        controller: _single,
                        selectedItem: field.value,
                        isSelectionControlled: true,
                        onChanged: field.didChange,
                        typingMode: ItemDropperTypingMode.typing,
                        enabled: field.widget.enabled,
                        hintText: 'Choose a favorite',
                        onSearchChanged: (value) =>
                            setState(() => _singleQuery = value),
                      ),
                    ),
                  ),
                  Text('Single search: $_singleQuery'),
                  const SizedBox(height: 20),
                  ItemDropperFormField<List<ItemDropperItem<String>>>(
                    initialValue: const [],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (value) => (value?.length ?? 0) < 2
                        ? 'Choose at least two fruits.'
                        : null,
                    onSaved: (value) => _savedMulti = List.of(value ?? []),
                    editorBuilder: (field) => _editor(
                      label: 'Other fruits',
                      commandKey: 'multi',
                      controller: _multi,
                      compact: compact,
                      child: MultiItemDropper<String>(
                        typingMode: ItemDropperTypingMode.typing,
                        items: items,
                        controller: _multi,
                        selectedItems: field.value,
                        isSelectionControlled: true,
                        onChanged: field.didChange,
                        enabled: field.widget.enabled,
                        hintText: 'Choose two or more',
                        onSearchChanged: (value) =>
                            setState(() => _multiQuery = value),
                      ),
                    ),
                  ),
                  Text('Multi search: $_multiQuery'),
                  const SizedBox(height: 16),
                  // Keep form actions in the same side column as the commands.
                  // Popups match the field width and leave this column reachable.
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: SizedBox(
                      width: compact ? 48 : 176,
                      child: Column(
                        children: [
                          if (compact) ...[
                            IconButton(
                              key: const ValueKey('validateForm'),
                              tooltip: 'Validate and save',
                              onPressed: _validateAndSave,
                              icon: const Icon(Icons.check_circle),
                            ),
                            IconButton(
                              key: const ValueKey('resetForm'),
                              tooltip: 'Reset form',
                              onPressed: _resetForm,
                              icon: const Icon(Icons.restart_alt),
                            ),
                          ] else ...[
                            FilledButton(
                              key: const ValueKey('validateForm'),
                              onPressed: _validateAndSave,
                              child: const Text('Validate and save'),
                            ),
                            TextButton(
                              key: const ValueKey('resetForm'),
                              onPressed: _resetForm,
                              child: const Text('Reset form'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_status.isNotEmpty) Text(_status),
                ],
              ),
            ),
          );
        },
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
