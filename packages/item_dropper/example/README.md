# Item Dropper Example

This example uses the local `item_dropper` 3.0.0 package and `material_ui: ^1.14.0`.
It requires Flutter 3.47+ and Dart 3.13+.
Material imports come from `package:material_ui/material_ui.dart`.

## Features Demonstrated

- **Single-Select Dropdown**: Choose your favorite fruit from a list
- **Multi-Select Dropdown**: Select multiple colors with pre-selected items and a max limit of 4

## Running the Example

From this example folder:

```bash
flutter pub get
flutter run
```

## What This Shows

This minimal example demonstrates:

- Basic setup for both widget types
- How to handle selection changes
- Explicit parent-controlled selection with `isSelectionControlled: true`
- Pre-selecting items in multi-select
- Setting a maximum selection limit
- Displaying selected items

For more advanced features (custom styling, add/delete items, group headers, etc.),
see the [main package documentation](https://pub.dev/packages/item_dropper).
