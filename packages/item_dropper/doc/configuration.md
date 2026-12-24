# Configuration reference

See the [usage guide](../README.md) for examples and the [release notes](../CHANGELOG.md)
for the 3.0.0 changes. Import `package:item_dropper/item_dropper.dart` in your app.
Requires Flutter 3.47+ and Dart 3.13+. For Material widgets and styling, declare
`material_ui: ^1.14.0` in your app and import
`package:material_ui/material_ui.dart`.

## Selection

| Widget | Selection | Change callback | Extra options |
| --- | --- | --- | --- |
| `SingleItemDropper<T>` | `selectedItem: ItemDropperItem<T>?` | `onChanged(ItemDropperItem<T>?)` | `isSelectionControlled` |
| `MultiItemDropper<T>` | `selectedItems: List<ItemDropperItem<T>>?` | `onChanged(List<ItemDropperItem<T>>)` | `isSelectionControlled`, `maxSelected`, `selectedChipDecoration` |

`onChanged` is required. Parent-driven selection updates are silent.
`isSelectionControlled` defaults to `false`, so the supplied value is initial-only.
Set it to `true` to make the parent authoritative on every rebuild; for Multi, a
null list then means empty. A null `maxSelected` means no limit; lowering a
limit preserves existing choices but blocks further additions.
Chip decoration is set through `MultiItemDropper.selectedChipDecoration` and
defaults to theme-based styling. Selection mode is never inferred from whether
the supplied value is null or has changed. Unchanged controlled Single values
preserve the current draft and caret; an actual parent selection change replaces
them silently. Escape and unmatched, non-empty blur restore the committed value;
an exact label match commits on blur, and empty text clears the selection.
Debug builds warn once per dropdown if a changed parent selection would be
ignored in uncontrolled mode, including edits to the same multi-selection list.
Set `isSelectionControlled: true` to apply those updates. Unchanged parent values
and echoes of the current user selection do not warn. Diagnostics retain their
comparison snapshot only in debug builds.

## Shared options

| Option | Default | Purpose |
| --- | --- | --- |
| `items` | Required | `List<ItemDropperRow<T>>` of choices and optional group headers |
| `enabled` | `true` | Enable selection and editing |
| `hintText` | `null` | Field placeholder |
| `typingMode` | `automatic` | Platform defaults, browse, typing, or searchButton |
| `sizing` | `ItemDropperSizing()` | Base content height, field width, popup width/height and custom row height |
| `style` | `ItemDropperStyle()` | Field/popup text, field decoration, elevation and scrollbar |
| `search` | `null` | Custom matching, sorting, groups and remote loading |
| `controller` | `null` | App-owned open/close/focus/clear commands |
| `onSearchChanged` | `null` | Observe raw user text edits, without waiting |
| `onAddItem` | `null` | Return an accepted item, or null to cancel |
| `onDeleteItem` | `null` | Delete a marked row after confirmation; update your data source |
| `showDropdownPositionIcon` | `true` | Show open/close arrow |
| `showClearButton` | `true` | Show clear button; multi-select clears search before clearing selections |
| `popupItemBuilder` | `null` | Build typed choice rows from context, item and selected state |
| `popupGroupHeaderBuilder` | `null` | Build value-free group labels from context and `ItemDropperGroupHeader` |
| `popupAddItemBuilder` | `null` | Build add actions from context and `ItemDropperAddAction` (search text and localized label) |
| `localizations` | English | User-facing text and accessible labels |
| `inputKey` | `null` | Key for the input; prefer controller commands for normal use |
| `testHooks` | `null` | Narrow keyboard-navigation factory for app-level widget tests |

See [typing modes](../README.md#typing-and-search) for platform defaults and
[upgrading](#upgrading) for the old typing flags.

## Sizing

| Option | Default | Purpose |
| --- | --- | --- |
| `baseContentHeight` | `48` | Reference height before borders for fields, selected chips and automatic rows at font size 14 and normal text scale |
| `width` | `null` | Fill bounded parents; use 240 pixels when unbounded |
| `popupWidth` | `null` | Match the measured field width |
| `maxDropdownHeight` | `200` | Cap the popup's height |
| `itemHeight` | `null` | Optional exact popup row extent for custom content |

`baseContentHeight` must be finite and at least 24 logical pixels. The field and
chips scale with the field font. Automatic popup rows scale with the popup font.
Both follow system text scaling, keep at least 24 pixels of content height and
grow to fit taller text. Chips wrap and expand the field. Controls such as chip
removal buttons have 24–48 pixel targets.

For example, `ItemDropperSizing(baseContentHeight: 36, itemHeight: 50)`
gives a 38-pixel empty field at the default font, border and text scale.
Only popup rows have a fixed height of 50 pixels. Custom builders must fit
that extent even at larger text scales. Omit `itemHeight` for automatic rows.

Every popup width is fitted to the safe viewport. Popup height is bounded by
available space above or below the field, accounting for keyboard insets.
Explicit widths must be finite and non-negative. Popup dimensions must be
finite and positive. Use `Expanded` inside a `Row`. In layouts that measure
intrinsic sizes, such as an `AlertDialog`, specify a finite width. Small fonts
and short rows can make touch targets too small. See the
[sizing example](../README.md#sizing-and-accessibility).

## Styling

Both dropdowns accept the same `ItemDropperStyle`:

| Option | Default | Purpose |
| --- | --- | --- |
| `fieldTextStyle` | Theme color, font size 14 | Input and selected-chip text |
| `popupTextStyle` | Field font size, theme color | Choice and add-action text |
| `popupGroupHeaderStyle` | Popup font size, bold, theme color | Independent group-header text styling |
| `fieldDecoration` | Theme-based border and background | Field container decoration |
| `elevation` | `4` | Popup shadow elevation |
| `showScrollbar` | `true` | Show the popup scrollbar |
| `scrollbarThickness` | `6` | Scrollbar width in logical pixels |

Text styles merge with the default styles. Larger header or active highlight
fonts can enlarge automatic rows; an explicit `sizing.itemHeight` fixes the
extent instead. `popupGroupHeaderBuilder` replaces header content when you need
custom backgrounds, padding or layout. `selectedChipDecoration` applies only to
Multi and is passed directly to `MultiItemDropper`, outside the shared style.

## Search options

Both dropdowns accept `ItemDropperSearch<T>`:

Omit `search` for built-in matching. For remote search, start with `load` alone;
use a stable method tear-off such as `load: catalog.searchItems`. `sourceKey` is
only needed to preserve requests across newly created loader closures. Include
every captured data-source parameter in that key; changing it invalidates old
results. The package does not infer source identity from a closure's captures.

The options control three independent parts of search:

| Part | Options | Effect on remote requests |
| --- | --- | --- |
| Matching and ordering | `filter`, `compare`, `retainGroupHeaders`, `foldDiacritics` | Apply to current results without reloading; an explicit filter also applies after `load` |
| Presentation | `highlightMatches`, `matchHighlightStyle` | Restyle default rows without reloading |
| Remote loading | `load`, `sourceKey`, `debounce`, `onError` | Source changes invalidate requests; debounce changes reschedule only a pending timer; the latest error callback handles failures |

| Option | Default | Purpose |
| --- | --- | --- |
| `filter` | `null` | Match normal rows during search; receives the item and trimmed, case-preserved text |
| `compare` | `null` | Sort rows using search text; equal scores keep source order |
| `load` | `null` | Return authoritative `Future<List<ItemDropperRow<T>>>` results for a query, including an empty one |
| `sourceKey` | `null` | Identify the remote data when a new search function is built; otherwise the function is used |
| `retainGroupHeaders` | `true` | Show headers only for groups with matching, unselected rows during search |
| `foldDiacritics` | `true` | Match canonically decomposable accents, such as cafe/Café; not general transliteration |
| `highlightMatches` | `true` | Bold/underline literal label matches in default rows |
| `matchHighlightStyle` | `null` | Override match emphasis, inheriting other row styling |
| `debounce` | `250 ms` | Wait before starting a changed remote query |
| `onError` | `null` | Receive current request errors after error feedback is set |

Sorting stays within displayed groups. Headers are structural and do not go through
`filter` or `compare`. Custom rows handle their own highlighting; headers and add
actions are not highlighted. Remote rows need not occur in the local `items` list.
See the [runnable async example](../README.md#asynchronous-loading-and-remote-search)
and [how to keep results across rebuilds](../README.md#remote-search-and-screen-rebuilds).

After a loader failure, the popup shows a Retry button that requests the same
query again. Its label is `ItemDropperLocalizations.retrySearch`. Deleting an item
while a query is still debouncing restarts that query automatically, so the
results continue to match the field text.

If a single-select field loses focus during a search, the popup closes and the
pending query can finish. A matching label replaces the draft with its original
spelling. A failed lookup or no match restores the previous selection. Clearing
the field or pressing Escape cancels the pending validation.

## Item properties and custom rows

| Property | Default | Purpose |
| --- | --- | --- |
| `value` | Required | Your typed value |
| `label` | Required | Display text |
| `isEnabled` | `true` | Whether the row can be selected |
| `isDeletable` | `false` | Offer delete confirmation when a callback exists |

`items` and remote results accept the sealed `ItemDropperRow<T>` hierarchy:
`ItemDropperItem<T>` holds a value, `ItemDropperGroupHeader` holds only its label,
and `ItemDropperAddAction` holds a query and localized label. Headers compare and
hash by their label; no dummy value participates. Selection APIs remain typed
choices. Keyboard navigation skips headers and disabled rows. When no row is
highlighted or hovered, ArrowDown highlights the first selectable row and
ArrowUp highlights the last.

```dart
final rows = <ItemDropperRow<int>>[
  const ItemDropperGroupHeader(label: 'Fruit'),
  const ItemDropperItem(value: 1, label: 'Apple'),
];
```

Choice equality includes value, label, `isEnabled` and `isDeletable`. Each kind
of row has its own optional builder. The dropdown handles taps and selection.

```dart
popupItemBuilder: (context, item, selected) => Text('${item.value}: ${item.label}'),
popupGroupHeaderBuilder: (context, header) => Text(header.label),
popupAddItemBuilder: (context, action) => Text('Create ${action.searchText}'),
```

### Adding and deleting items

- Return an item from `onAddItem` to select it, or null to cancel. Save it in
  your data source to include it in future searches.
- Set `isDeletable: true` on an item and supply `onDeleteItem` to offer deletion
  by right-click or long press. After confirmation, the dropdown updates the
  selection and calls `onChanged` if necessary. Remove the item from your data
  source in `onDeleteItem`.
- Removing a chip only changes the selection. The multi-select clear button
  clears search text first, then the selection on a second press.

## Labels and forms

Override text and labels with `ItemDropperLocalizations`, for example:

```dart
localizations: const ItemDropperLocalizations(
  clearButtonLabel: 'Clear choices',
  openDropdownLabel: 'Open choices',
  closeDropdownLabel: 'Close choices',
  singleSelectFieldLabel: 'Choose a fruit',
  removeChipButtonLabel: 'Remove {label}',
  noResultsFound: 'No matches',
),
```

Loading/errors, retry, delete confirmation, keyboard controls and announcements have
settings too. For different sentence order, override the `format…` methods.

### Forms

Wrap the dropdown in `ItemDropperFormField<V>` inside a Flutter `Form`. Use
`isSelectionControlled: true` so the editor follows the form value. Both
examples use the [fruit list](../README.md#basic-use).

```dart
ItemDropperFormField<ItemDropperItem<String>>(
  validator: (item) => item == null ? 'Choose a fruit.' : null,
  autovalidateMode: AutovalidateMode.onUserInteraction,
  editorBuilder: (field) => SingleItemDropper<String>(
    items: items,
    selectedItem: field.value,
    isSelectionControlled: true,
    onChanged: field.didChange,
    enabled: field.widget.enabled,
  ),
)
```

For multi-select, use a list as the field value.

```dart
ItemDropperFormField<List<ItemDropperItem<String>>>(
  initialValue: const [],
  validator: (items) => (items?.length ?? 0) < 2 ? 'Choose two fruits.' : null,
  editorBuilder: (field) => MultiItemDropper<String>(
    items: items,
    selectedItems: field.value,
    isSelectionControlled: true,
    onChanged: field.didChange,
    enabled: field.widget.enabled,
  ),
)
```

Call `validate()`, `save()` or `reset()` on the form state. Reset restores the
initial selection and clears unfinished text, focus and popups. Use an immutable
list for a multi-select `initialValue` and let the wrapper own the editor key.
Use `onSaved` to store the value and `errorBuilder` to customize error feedback.

### Controllers

Create one `ItemDropperController()` per dropdown in your widget’s `State`,
pass it as `controller` and dispose it with the state. Call `open()`, `close()`,
`focus()` or `clear()` from event handlers. The controller’s `clear()` clears
both search text and selection. Commands have no effect while detached or
after disposal. Wait for the route transition to finish before opening or
focusing a field in a dialog.

## Upgrading

**From 2.0**, remove `compact: false` or replace `compact: true` with
`baseContentHeight: 24` in `ItemDropperSizing`.

**From 1.x**, follow the [installation steps](../README.md#install) and use
`package:material_ui/material_ui.dart` for Material widgets and styling.

| Previous setting | Current equivalent |
| --- | --- |
| Parent updates the selection | Set `isSelectionControlled: true` |
| `showKeyboard: true` | `typingMode: ItemDropperTypingMode.typing` |
| `showKeyboard: false` with `searchEnabled: true` | `typingMode: ItemDropperTypingMode.searchButton` |
| `showKeyboard: false` with search disabled | `typingMode: ItemDropperTypingMode.browse` |
| `showDeleteAllIcon` | `showClearButton` |
| Text, decoration, elevation and scrollbar options | `style: ItemDropperStyle(...)`. Keep `selectedChipDecoration` on `MultiItemDropper` |
| Field width, popup dimensions and row height | `sizing: ItemDropperSizing(...)`. Omit `width` for automatic sizing |
| `minFieldHeight`, `fieldContentPadding` | Use `baseContentHeight` for height and Flutter’s `Padding` for outer spacing |
| `isGroupHeader` | `ItemDropperGroupHeader` and `popupGroupHeaderBuilder` |
| `isAddItem` | `onAddItem` generates an `ItemDropperAddAction`. Customize it with `popupAddItemBuilder` |

Omit `typingMode` for platform defaults. If you used `searchEnabled` alone,
choose `searchButton` to show the search control on every platform.
For accent-sensitive matching or plain text, set `foldDiacritics` or
`highlightMatches` to `false` in [search options](#search-options).

## Dependency hooks and removed internals

2.0 removes the broad `dependencies` widget parameter and its bundles of
factories for focus, selection, chip layout, filtering, decoration and
announcements. `ItemDropperTestHooks` retains one stable app-level seam:
`keyboardNavigationFactory` can replace or observe keyboard navigation in a
real widget test. Other internal helpers remain owned by the widgets.
`ItemDropperDecorationBuilder` is no longer exported by the package entry point.

Use the supported customization options:

- `search.filter`, `search.compare` and `search.load` for matching, ordering and
  remote results.
- `style.fieldDecoration`, style text options and Multi's
  `selectedChipDecoration` for styling.
- `popupItemBuilder`, `popupGroupHeaderBuilder` and `popupAddItemBuilder` for row
  contents.
- `ItemDropperController` for open, close, focus and clear commands.
- `ItemDropperTestHooks` for injecting a keyboard-navigation manager when a
  widget test needs to observe or customize key handling.

Filtering memoizes the latest result internally. Each dropdown retains a snapshot
of row references to detect in-place list edits on parent rebuilds; replacing the
list is detected by identity. Query, selection and policy changes refresh results.
Decorations use the current theme and focus state. There are no public cache
adapters, initialization notifications or invalidation hooks.

2.0 also removes `DecorationCacheManager`, `decorationCacheFactory`,
`createDecorationCacheManager`, filter `initializeItems`/`clearCache`/
`invalidate`/`clearFilterCache`, `onFilterCacheInvalidated`, the unused
`selectedCount` filtering argument, and `kScrollDebounceDelay`.

Other removed internals include the `ItemDropperRenderUtils` facade,
`AddItemResult`, `ControlledValueSync`, `ItemDropperValueEquals`,
`ItemDropperItemsUtils.areItemsEqual`, `ItemDropperItemsUtils.hasItemsChanged` and
both `kListComparisonThreshold` names. Code importing files under `src/` must be
migrated to the public options above; these helpers do not have compatibility
aliases. For application-owned comparisons, use direct equality or Flutter's
`listEquals` where order matters. Thresholds need no replacement.
