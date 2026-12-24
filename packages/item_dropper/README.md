# Item Dropper

Flutter dropdowns for single and multiple selections. Search a local list or
[load items asynchronously](#asynchronous-loading-and-remote-search) from an API
or database. Both widgets support keyboard navigation, forms and dark mode.
Multi-select shows each choice as a removable chip.

## Install

Requires Flutter 3.47+ and Dart 3.13+.

Add `item_dropper` to **your Flutter app’s `pubspec.yaml`**. Include
`material_ui` if your app imports Material widgets or styles as shown below.

```yaml
# my_app/pubspec.yaml
dependencies:
  item_dropper: ^3.0.0
  material_ui: ^1.14.0
```

Run `flutter pub get` in your app’s directory, then import the packages in Dart.

```dart
import 'package:item_dropper/item_dropper.dart';
import 'package:material_ui/material_ui.dart';
```

## Basic use

Define the choices and selections in your widget’s `State`.

```dart
final items = const [
  ItemDropperItem(value: 'apple', label: 'Apple'),
  ItemDropperItem(value: 'banana', label: 'Banana'),
  ItemDropperItem(value: 'orange', label: 'Orange'),
];
ItemDropperItem<String>? favorite;
List<ItemDropperItem<String>> selected = [];
```

### Single-select

```dart
SingleItemDropper<String>(
  items: items,
  selectedItem: favorite,
  isSelectionControlled: true,
  onChanged: (item) => setState(() => favorite = item),
)
```

### Multi-select

```dart
MultiItemDropper<String>(
  items: items,
  selectedItems: selected,
  isSelectionControlled: true,
  maxSelected: 2,
  onChanged: (items) => setState(() => selected = items),
)
```

Use `isSelectionControlled: true` when the parent can change the selection.
Otherwise, the dropdown manages the selection after the initial build.

## Typing and search

By default, users can type on desktop and browse on mobile. Web follows the
target platform. Set `typingMode` to override this behavior.

| `ItemDropperTypingMode` | Behavior |
| --- | --- |
| `automatic` | Use the platform default |
| `browse` | Choose from the list without typing |
| `typing` | Type directly in the field |
| `searchButton` | Tap to type, then return to browsing when the popup closes |

Local search ignores case and accents, so `cafe` matches `Café`. See
[search options](doc/configuration.md#search-options) for custom matching,
sorting and highlighting.

## Asynchronous loading and remote search

Both dropdowns accept `ItemDropperSearch.load`. The loader receives an empty
query when the list opens, then the typed query after a 250 ms pause.
The popup shows loading, empty and error states, including **Retry**.

Paste this offline example into `lib/main.dart`. Type `new` to filter the list
or `zzz` to see the empty state.

```dart
import 'package:item_dropper/item_dropper.dart';
import 'package:material_ui/material_ui.dart';

Future<List<ItemDropperRow<String>>> loadStates(String query) async {
  await Future<void>.delayed(const Duration(milliseconds: 600));
  const states = [
    'California',
    'New Jersey',
    'New Mexico',
    'New York',
    'Texas',
  ];
  final text = query.toLowerCase();
  return [
    for (final state in states)
      if (state.toLowerCase().contains(text))
        ItemDropperItem(value: state, label: state),
  ];
}

void main() {
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SingleItemDropper<String>(
            items: const [],
            hintText: 'Search states',
            typingMode: ItemDropperTypingMode.typing,
            sizing: const ItemDropperSizing(width: 300),
            search: const ItemDropperSearch<String>(load: loadStates),
            onChanged: (item) => debugPrint(item?.label),
          ),
        ),
      ),
    ),
  );
}
```

Replace the body of `loadStates` with your API or database call. The dropdown
ignores late responses from older searches.

### Remote search and screen rebuilds

Pass a top-level function or a method such as `load: catalog.searchItems`
to keep results across rebuilds. If you create a new function in `build`,
give it a `sourceKey` that changes whenever the data source changes.

```dart
search: ItemDropperSearch<String>(
  sourceKey: (catalog, categoryId),
  load: (query) => catalog.searchItemsFor(categoryId, query),
),
```

## Sizing and accessibility

By default, the field fills a bounded parent and the popup matches its width.
Use `baseContentHeight` to adjust fields, chips and popup rows together.

```dart
sizing: const ItemDropperSizing(width: 300, baseContentHeight: 36),
```

At the default font and text scale, this gives 36-pixel chips and a 38-pixel
bordered field. Keep the default height of 48 for larger touch targets.

## Reference

- [Example app](example/lib/main.dart) and [interactive tester](../../README.md)
- [Forms](doc/configuration.md#forms) and [controllers](doc/configuration.md#controllers)
- [Custom rows, adding and deleting items](doc/configuration.md#item-properties-and-custom-rows)
- [All configuration options](doc/configuration.md) and [API documentation](https://pub.dev/documentation/item_dropper/latest/)
- [Upgrade guide](doc/configuration.md#upgrading) and [release notes](CHANGELOG.md)
- [MIT license](LICENSE)
