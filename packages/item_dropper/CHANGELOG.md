# Changelog

## 3.0.0

### Breaking changes

- Removed `ItemDropperSizing.compact`. Omit `compact: false` to keep the
  defaults. Use `baseContentHeight: 24` for the closest match to `compact: true`.

### Added

- `ItemDropperSizing.baseContentHeight` sets the reference height of fields,
  selected chips and automatic popup rows. It defaults to 48 logical pixels
  and accepts finite values of at least 24. `itemHeight` still overrides only
  popup rows.
- The tester and example display the package version using the new
  `itemDropperVersion` constant.

### Fixed

- Multi-select checks `maxSelected` before calling `onAddItem`, including when
  the user submits a typed value with Enter.
- Multi-select now announces newly created selections and applies the same
  focus and temporary search behavior as picking an existing item.
- Both dropdowns close their popups when focus leaves the control.
- Dismissing multi-select clears its keyboard target. Reopening with the
  dropdown arrow restores keyboard navigation from the text field.
- Both dropdowns skip popup positioning until Flutter has measured the field,
  avoiding a layout assertion during early builds.
- On focus loss, single-select displays the original label for a matching
  draft and clears whitespace-only input.
- Single-select waits for a pending remote search before validating a draft
  on blur. A late reply cannot replace a newer edit or reopen the popup.
- Clearing a single-select field ends editing and clears the selection even
  when a choice has an empty or whitespace-only label.
- With no highlighted or hovered row, ArrowDown starts at the first selectable
  row and ArrowUp starts at the last.
- Repeated occurrences of the same row object now have independent hover,
  keyboard highlighting and separator placement.
- Popup list builds no longer request an extra frame for hover cleanup.

## 2.0.0

### Material UI migration

- All Material widgets and public styling types now use
  `package:material_ui/material_ui.dart` (`material_ui: ^1.10.0`). Apps should
  use the same import when supplying Material types such as `InputDecoration`
  or `ThemeData`. Requires Flutter 3.47 or later and Dart 3.13 or later.

### Added

- `ItemDropperStyle` and `ItemDropperSizing` group the shared visual and sizing
  options. Both dropdowns support independent group-header text styling,
  scrollbar visibility and scrollbar thickness; Multi keeps
  `selectedChipDecoration` directly on its constructor.
- A localized Retry button after remote-search failures, including retrying the
  same query without closing the popup.
- A debug-only warning when a changed parent selection is ignored because
  `isSelectionControlled` is false. It appears once per dropdown, detects
  in-place multi-selection edits, and excludes echoes of the current selection.
- Narrow `ItemDropperTestHooks` with a keyboard-navigation manager factory for
  app-level widget tests that need to replace or observe key handling.
- Sealed `ItemDropperRow<T>` hierarchy with value-free `ItemDropperGroupHeader`
  and `ItemDropperAddAction` rows. Source/remote lists accept rows; selection
  callbacks keep typed choices. Header rendering uses `popupGroupHeaderBuilder`
  or the default header. Generated add actions
  no longer implement a choice whose value getter throws.
- Separate `popupAddItemBuilder` callback with `ItemDropperAddAction` (query and
  localized label). `popupItemBuilder` no longer receives generated add-action
  sentinels, so custom item builders can read typed values safely.
- Remote/custom search and sorting, with accent folding and match highlighting
  enabled by default. Both can be disabled through `ItemDropperSearch`.
- Controllers, form support and shared typing modes for both dropdowns.
  `typingMode` replaces the removed `showKeyboard` and `searchEnabled` flags;
  see the [upgrade guide](doc/configuration.md#upgrading).
- Automatic field width, separate popup width and flexible sizing, including
  explicit `compact: true` for smaller controls.
- Leak tracking in both widget-test suites, light/dark golden comparisons,
  a native tester integration workflow, and `tool/test_all.sh` to run all suites.
- Expanded native integration workflows for keyboard and pointer selection,
  controllers/forms, add/delete/disabled items, selection limits, scrolling and
  desktop resizing, optional/accent search, and deterministic remote failure,
  Retry and stale-response handling in both dropdowns.

### API migration

- Move shared visual arguments into `style: ItemDropperStyle(...)` and dimensions
  into `sizing: ItemDropperSizing(...)`. Sizing has five options: `compact`,
  `width`, `popupWidth`, `maxDropdownHeight` and `itemHeight`.
- Rename `showDeleteAllIcon` to `showClearButton`. Clearing selections and
  removing selected chips do not delete source items; source deletion requires
  both `onDeleteItem` and a choice's `isDeletable: true`.
- Remove `isGroupHeader` and `isAddItem` from `ItemDropperItem` construction.
  Use the separate row types and row builders; labels no longer classify rows.
- Source lists and remote loaders use `ItemDropperRow<T>`; selected values and
  choice callbacks continue to use `ItemDropperItem<T>`.

### Removed

- `ItemDropperStyle.selectedChipDecoration`. Pass `selectedChipDecoration`
  directly to `MultiItemDropper`; the shared style no longer accepts an option
  that Single ignores. Theme defaults and custom chip rendering are unchanged.
- `ItemDropperSizing.minFieldHeight` and `fieldContentPadding`. Field height now
  follows typography, text scaling and compact density without separate minimum
  or padding overrides. `itemHeight` remains a popup-only option for custom row
  builders. Use Flutter's `Padding` for space around the field.

- Debug-only warnings and counters for repeatedly rebuilt search loaders.
  Request identity remains explicit: use a stable loader function, or supply
  `sourceKey` when rebuilding interchangeable closures. Matching and presentation
  options do not invalidate remote requests.
- The internal `ItemDropperRenderUtils` forwarding facade and `AddItemResult`
  wrapper. Popup composition calls rendering helpers directly; add-action
  handling returns a boolean and delivers accepted choices through its callback.
- The broad `dependencies` widget parameter, public dependency bundles and
  their factory callbacks. Widgets construct internal helpers directly;
  `ItemDropperTestHooks` retains a narrow keyboard-navigation factory for
  app-level widget tests. `ItemDropperDecorationBuilder` is no longer exported
  as an application extension point.
- Unused cache compatibility APIs: `DecorationCacheManager`,
  `decorationCacheFactory`, `createDecorationCacheManager`, filter
  `initializeItems`/`clearCache`/`invalidate`/`clearFilterCache`,
  `onFilterCacheInvalidated`, the unused `selectedCount` filtering argument,
  and `kScrollDebounceDelay`. Custom filters compute from current inputs;
  decoration is built internally from theme, focus and public styling options.

### Changed defaults

- `ItemDropperSizing.width` now defaults to `null` for automatic width; replace
  explicit `double.infinity` with null or omit it. Explicit widths must be
  finite and non-negative. Automatic width fills bounded parents and uses a
  240-pixel fallback when unbounded. Both field-matching and explicit popup
  widths fit within the safe viewport; popup height remains capped by available
  space and `maxDropdownHeight`.
- `foldDiacritics` and `highlightMatches` now default to `true` in both
  dropdowns, including when `search` is omitted. Built-in matching treats
  canonically decomposable accented letters like their base letters (for
  example, å/ä match a, ñ matches n, and ü matches u), and default popup rows
  emphasize matching text. This matching is not language-specific; letters
  distinct in some languages can match. To retain accent-sensitive matching
  and plain rows, pass
  `search: ItemDropperSearch(foldDiacritics: false, highlightMatches: false)`.
- `isSelectionControlled` is now a non-null boolean defaulting to `false` for
  both dropdowns. Parent-controlled callers must set it to `true`; null no longer
  selects a legacy inferred mode.
- Theme-based colors and 14-point text (previously 10), with font-based field
  and row heights. The default bordered field is 50 pixels tall.
- Desktop typing and matching group headers are enabled by default.
- Multi-select popup height defaults to 200 pixels (previously 300).

### Fixed

- Adapt the tester's demo columns to the available window width, preventing
  compressed controls and horizontal overflows in small windows and native
  integration runs. Resizing preserves demo selections and settings.
- Preserve single-select draft text and caret through unrelated controlled
  parent rebuilds, including rebuilds from `onSearchChanged`. An actual parent
  selection change still updates the editor silently.
- Preserve the committed single selection while editing. Escape restores its
  label; leaving the field with an unmatched non-empty draft restores it too.
  Empty text clears the selection and an exact label match commits on blur.
- Suppress duplicate add actions for accent-folded exact matches in both
  dropdowns, including when no search policy is supplied.
- Restart a pending debounced remote query after deletion instead of leaving
  old results under the new text. Stale responses cannot reinsert deleted items.
- Key chip focus nodes by stable chip identity and defer removed-node disposal
  until after the frame. Cancel pending focus when selection or lifecycle changes.
- Refresh measured chip heights when layout changes and reclaim suffix-button
  space on later chip rows, including removal-button hit areas and RTL layout.
- Memoize filter results, avoid copying multi-selection collections on every
  read, and prune unused row-hover notifiers. Hover updates do not refilter the
  entire dropdown.
- Report unexpected scroll/layout errors rather than swallowing them, and guard
  deferred callbacks against disposal or stale generations.
- Clicking a filtered popup row keeps the field focused until selection commits.
  Blur validation can no longer replace the results between mouse-down and
  mouse-up (for example, selecting "Number 1" after clicking "Number 10").
- Text/icon alignment, chip wrapping, popup placement and dialog layout.
- Selection, deletion, empty results, keyboard navigation, RTL and accessibility.
- Search rebuilds, stale responses, controller lifecycle and callback ordering.
- A simpler tester with advanced controls and a stable, top-aligned sizing dialog.
- Keep controller and form-demo commands reachable beside open popups, including
  narrow layouts, and close popups when validating or resetting the form.
- Initialize tester window management only on supported desktop platforms.

See the [README](README.md) and [configuration reference](doc/configuration.md)
for examples, options and upgrade details.

## 1.1.0 - 2026-10-12

### Added

- Add `searchEnabled` to `SingleItemDropper`, defaulting to `false`. With
  `showKeyboard: false` and `searchEnabled: true`, users can browse without
  opening the virtual keyboard and explicitly enable typing with a keyboard
  button. Closing the dropdown resets the temporary override.
- Add customizable `activateSearch` and `hideSearchKeyboard` localization strings
  for the keyboard toggle's tooltip and accessible label.

### Fixed

- Hide the insertion cursor when single-select typing is disabled.
- Keep optional search controls within the standard field height, with stable
  button dimensions and padding. The same keyboard icon is used in both states;
  the prohibition sign appears only when typing is disabled. Use the outer
  button circle as its ring, rendering it consistently under Material 2 and
  Material 3 themes.

## 1.0.0 - 2026-09-29

### Breaking changes

- Add-item action rows no longer have a placeholder value. Reading their
  `.value` throws a `StateError`. Custom `popupItemBuilder` implementations must
  check `item.isAddItem` and render add rows using their label before reading
  `.value` for normal items.

### Fixed

- Reorder multi-select chips when the parent only changes `selectedItems` order,
  including in-place reordering, and keep keyboard deletion synchronized.
- Preserve the chosen single-select item on blur when multiple items have the
  same label, rather than resolving its text to the first matching item.
- Refresh single-select text and multi-select chips when the parent updates a
  selected item's label or properties without changing its value. Explicit
  single-select choices also retain and report the updated item contents.
- Detect in-place item-list changes on parent rebuilds in both dropdowns using
  saved snapshots, refreshing search caches for additions, removals, reordering,
  and replaced row labels or properties.
- Open the single-select popup from its arrow button even when the field already
  has focus and no focus-change event occurs.
- Check live widget mount state before deferred keyboard scrolling instead of
  retaining the mount state from when the key event was handled.
- Use the effective rendered row height for keyboard scrolling in both dropdowns
  and for single-select search scrolling and selected-item centering, including
  heights derived from `popupTextStyle`.
- Apply parent changes to multi-select `maxSelected`, including removing the
  limit with null. Lowering the limit preserves existing selections while
  preventing further additions until the selection is below the new limit.
- Synchronize multi-select chip keyboard focus and dispose obsolete chip focus
  nodes after parent-driven selection changes.
- Honor popup `elevation` in both dropdowns, including multi-select information
  overlays, and pass multi-select `showScrollbar` and `scrollbarThickness` through
  to the popup renderer. Parent updates apply while the popup is open; defaults
  remain elevation `4.0`, persistent scrollbar visibility, and thickness `6.0`.
- Wire single-select item deletion to right-click and long-press confirmation,
  clearing the selection and text when the selected item is deleted.
- Allow creating the first item from an empty single- or multi-select dropdown.
  Add-action rows no longer borrow a placeholder value from an existing item.
- Clear single-select text when the parent changes `selectedItem` from a value
  to null. Preserve user selections on rebuilds when the parent value is
  unchanged, including explicit null and omitted arguments.
- Select a clicked single-select item directly, including when its label is a
  shorter prefix of the previous selection (for example, `Chanin 543C` → `chanin`).

### Changed

- Detecting in-place item changes compares item contents on each parent rebuild
  in O(n) time and retains an O(n) snapshot per dropdown. This is suitable for
  normal lists, but callers with very large lists should account for this cost.
- Centralize suffix-icon dimensions in shared dropdown constants and remove
  duplicated documentation, stale comments, and redundant control flow.

## 0.0.5 - 2026-09-07

### Fixed

- Close an open dropdown when Tab moves focus past its final suffix button.
- Keep the multi-select dropdown arrow in sync after closing the menu.

## 0.0.4 - 2026-07-15
- Several bugs were fixed; several deficiencies in architecture were addressed.

## 0.0.3 - 2026-04-26
- Fixed clear button hit testing for dropdown suffix icons.

## 0.0.2 - 2025-12-19
- Fixed items for pub.dev.

## 0.0.1 - 2025-12-08


### Added

#### Core Widgets

- `SingleItemDropper<T>` - Single-select dropdown with search functionality
- `MultiItemDropper<T>` - Multi-select dropdown with chip-based display
- `ItemDropperItem<T>` - Generic item model supporting any value type

#### Features

- Real-time search and filtering for both widgets
- Full keyboard navigation (arrow keys, Enter, Escape)
- Group headers for organizing items
- Add new items on-the-fly with `onAddItem` callback
- Delete items from the list with `onDeleteItem` callback
- Smart dropdown positioning (automatically positions above or below based on screen space)
- Max selection limit for multi-select widget
- Disabled state support for both widgets

#### Customization

- Custom text styles for field, popup items, and group headers
- Custom decorations for field container and selected chips
- Custom popup item builder for complete rendering control
- Configurable dimensions (width, height, elevation)
- Scrollbar customization (visibility and thickness)
- Optional mobile keyboard display

#### Accessibility

- Screen reader support with semantic labels
- Live region announcements for selections
- Keyboard-only navigation support
- ARIA-compliant widget structure

#### Performance Optimizations

- Cached filtering results for fast search
- Decoration caching to prevent unnecessary rebuilds
- Smart rebuild throttling
- O(1) selection lookups with Set-based storage
- Debounced scroll animations

#### Architecture

- Manager pattern for clean separation of concerns
- `KeyboardNavigationManager` for unified keyboard handling
- `DecorationCacheManager` for efficient styling
- `LiveRegionManager` for accessibility announcements
- `MultiSelectFocusManager` for focus state tracking
- `MultiSelectOverlayManager` for overlay lifecycle
- `MultiSelectSelectionManager` for selection state

### Fixed

- None (initial release)

### Changed

- None (initial release)

### Deprecated

- None (initial release)

### Removed

- None (initial release)

### Security

- None (initial release)

---

## Future Releases

See [GitHub Issues](https://github.com/utilitybeltsoft/item_dropper/issues) for planned features
and bug reports.
