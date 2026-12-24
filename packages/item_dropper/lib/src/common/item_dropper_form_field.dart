import 'package:material_ui/material_ui.dart';

/// A form value, validation feedback and reset lifecycle for either dropdown.
///
/// `editorBuilder` receives the standard [FormFieldState]. Bind its `value` to
/// `selectedItem`/`selectedItems`, `didChange` to `onChanged`, and
/// `widget.enabled` to `enabled`. All other dropdown options stay on the editor.
/// Set `isSelectionControlled: true` on the editor so form value updates apply.
/// The wrapper renders errors below the editor, using [errorBuilder] when given.
///
/// Reset restores [initialValue] and recreates the editor subtree to discard
/// unfinished search, focus and popup state. Ordinary rebuilds preserve that
/// subtree. Let this wrapper own the reset key; a persistent GlobalKey on the
/// editor itself would preserve its State across resets.
/// Use an immutable list (for example `const []`) for multi-select initial values.
class ItemDropperFormField<V> extends FormField<V> {
  const ItemDropperFormField({
    super.key,
    required FormFieldBuilder<V> editorBuilder,
    super.initialValue,
    super.validator,
    super.onSaved,
    super.onReset,
    super.enabled,
    super.autovalidateMode,
    super.forceErrorText,
    super.errorBuilder,
    super.restorationId,
  }) : super(builder: editorBuilder);

  @override
  FormFieldState<V> createState() => _ItemDropperFormFieldState<V>();
}

class _ItemDropperFormFieldState<V> extends FormFieldState<V> {
  int _resetGeneration = 0;

  @override
  void reset() {
    _resetGeneration++;
    super.reset();
  }

  @override
  Widget build(BuildContext context) {
    // Keep FormField's registration, autovalidation and focus behavior intact.
    final editor = super.build(context);
    final error = errorText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KeyedSubtree(key: ValueKey(_resetGeneration), child: editor),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: true,
              child:
                  widget.errorBuilder?.call(context, error) ??
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
            ),
          ),
      ],
    );
  }
}
