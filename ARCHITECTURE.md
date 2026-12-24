# Item Dropper architecture

The package lives in `packages/item_dropper`; the tester app lives at the root.
The public entry point is `package:item_dropper/item_dropper.dart`.
The package and example require Flutter 3.47+ and Dart 3.13+. The tester
requires Flutter 3.50+ and Dart 3.14+ for desktop window management.
All three use `material_ui: ^1.14.0` for Material widgets and public styling types.

## Main responsibilities

| Component | Owns |
| --- | --- |
| `ItemDropperBase` | Shared immutable options, defaults, validation and typing-policy resolution |
| `ItemDropperState` | Route guard, search lifecycle, deletion handling, controller binding, localization, live region, field shell and popup construction |
| `SingleItemDropper` / `MultiItemDropper` State | Selection-specific updates, composition, layout measurement and resource disposal |
| `SingleSelectEditingController` | Single selection, text editing, validation and parent synchronization |
| `SingleSelectScrollCoordinator` | Selected-row centering and horizontal field scroll resets after layout |
| `ItemDropperPopupSession` | Field focus node, popup scroll controller and immediate resets, popup transitions, typing activation, lifecycle guards and disposal |
| `SingleSelectInteractionController` / `MultiSelectInteractionController` | Selection-specific focus and query handling, single-select draft validation and multi-select chip focus |
| `MultiSelectSelectionCoordinator` | Selection changes, parent updates, limits and announcements |
| `ItemDropperTypingSession` | Temporary typing, activation generations and deferred option/disable cleanup |
| `ItemDropperSearchController` | Remote requests, waiting timers, last response and stale-response checks |
| `ItemDropperSearchLifecycle` | Shared source-change refresh, result notifications and popup messages |
| `ItemDropperFilterController` | Local filtering, selected-value exclusion and add-item rows for both selection modes |
| `ItemDropperFilterMemo` | Latest filter result, input identity snapshot and validation of in-place list changes |
| `ItemDropperPopupConfiguration` / `ItemDropperRowStyle` | Popup rendering and row-layout inputs, independent of widget configuration |
| `ItemDropperInteractionHost` / selection interaction models | Live lifecycle/policy and mode-specific interaction contracts |
| `DropdownPopup`, `SingleSelectField`, `MultiSelectField` | Popup/field rendering and chip layout |
| `MultiSelectChipFocusNodeController` | Keyed chip nodes, field preparation, deferred focus requests and cancellation |
| `MultiSelectChipLayoutController` / `MultiSelectLayoutCalculator` | Measurement-key retention, measured chip geometry, text-line measurement and layout calculations |
| `ItemDropperControllerBinding` | External-controller attachment and safe handoff between widget instances |
| `ItemDropperFormField` | Form values/errors and rebuilding its editor on reset |

Rendering helpers receive popup/row configuration values, never a widget.
Interaction controllers use small lifecycle and selection-model interfaces; they
read live values through those contracts without accessing widget State APIs.
The app owns external controllers; widgets own their internal resources.
`ItemDropperState.initState` creates shared managers, calls the selection mode's
`initializeSelectionState`, then configures search. The base also constructs the
controller binding once and routes open, close and focus commands through the
popup session. Each selection mode handles its own clear command.
`ItemDropperState` applies typing and enabled changes before the selection mode
synchronizes parent values. Disabling cancels remote work immediately and
dismisses the popup after the frame if the field is still disabled.
Both interaction controllers extend `ItemDropperPopupSession`. The shared base
orders popup showing, dismissal, focus requests and teardown; hooks retain each
mode's scrolling, draft validation and chip-focus cleanup. `ItemDropperTypingSession`
continues to guard deferred typing activation inside that shared lifecycle.
An exiting route cannot open a popup. Popups are hidden while another route
covers their field, and exit cleanup cancels the closing route's focus/search
session before its field is removed.
`ItemDropperPopupRouteGuard` also waits for entrance animations and focus
restoration to settle before allowing a new popup. Covered routes may still
update their data without opening a popup.

## Selection and item changes

- Parent-driven selection updates do not call `onChanged`. Uncontrolled selections
  survive unrelated rebuilds. Multi-select excludes selected values from results.
  `isSelectionControlled` is shared in `ItemDropperBase`. In debug builds, the
  shared State retains a parent-selection snapshot and warns once when an
  uncontrolled update would be ignored. Echoes of the current selection do not
  warn; these diagnostic snapshots/checks are absent in release builds.
- Multi-select applies each selection update before calling `onChanged` inside
  the same update. Nested selection changes wait until the current update finishes.
- Popup rows use their index in the filtered list for hover, keyboard highlights
  and header separators, even when the same object appears more than once.
  Chip keys use the actual value and duplicate occurrence. Each
  chip has its own measurement key; the layout controller aggregates measurements.
  The focus-node controller prepares keyed nodes and cancels deferred requests
  when selection, enabled state or the logical focus target changes. The field
  composes these results into its wrap layout without scheduling focus itself.
- Source/remote lists use sealed `ItemDropperRow<T>` rows. Only choices carry a
  typed value; group headers carry a label and add actions carry query/label.
  Selection APIs keep `ItemDropperItem<T>`. Each row kind has its own rendering
  callback, so header/action rows never reach the typed choice builder.
- Add callbacks return an item to accept/select or null to cancel. The caller owns
  storage. After confirmation, the shared deletion handler rechecks the widget
  and source item, lets the selection mode remove the item from its selection,
  then calls the parent's delete callback. Both modes remove the cached remote
  result and clear row highlights before rebuilding.

## Search and saved state

Both fields use `TextField.onChanged` to send user edits to
`ItemDropperPopupSession.queryChanged`. Single-select marks the text as a
draft before searching. The session resets the scroll position, requests
results and clears stale highlights. Opening the popup for that edit reuses
the request. The parent receives the original text through `onSearchChanged`
after the field updates. Caret movement and programmatic text changes do
not report user edits.

Each field owns an `ItemDropperFilterController` that caches the latest result
in an `ItemDropperFilterMemo`. Single-select only filters by the field text
and offers an add row while the user is editing. Multi-select excludes selected
values and uses the selection version to detect changes. Both modes check the
full source list for an exact match before offering to add a new item.
Each memo retains an O(n) snapshot of row references to detect additions,
removals, replacements and reordering in the same source list on parent updates.
Changing list identity is detected directly; validating a same-identity list
scans the snapshot in O(n). Render-time hits compare the query, editing state,
source identity and selection state without rescanning the source. Search-policy
changes invalidate the memo. Labels are not separately cached or normalized in
advance; a filter miss computes from the current rows.
Group headers accompany non-empty matching groups by default; custom matching,
sorting, accent matching and highlighting share the same settings in both widgets.

Remote requests use the query and source key, or loader function when no key is
supplied. Equivalent parent rebuilds keep pending work/results/errors. A changed
source clears old data and refreshes an open popup. Waiting requests follow the
latest debounce setting; running requests use generation checks to reject stale
replies. Error reporting uses the latest callback. Explicit close, disable and
disposal cancel pending work. When a single-select field loses focus with a
draft that needs a remote match, the popup closes and that query can finish.
Validation uses only the current query's results while the draft remains
unchanged and unfocused. The loader handles transport cancellation.
Failed requests expose a localized Retry action for the same query. A confirmed
deletion restarts a still-debouncing query and invalidates older in-flight replies.
See the [plain-language examples](packages/item_dropper/README.md#remote-search-and-screen-rebuilds).

## Layout and accessibility

`ItemDropperSizing.baseContentHeight` sets the reference height before borders
at font size 14 and normal text scale. It defaults to 48 logical pixels and
accepts finite values of at least 24. Fields and chips scale with the field
font. Automatic rows scale with the popup font. Each uses the system text
scaler and allows at least 24 pixels for content. Taller text and wrapped
chips can increase the measured height.

`ItemDropperState.build` combines the field, popup and live region. It shares
the theme, search and suffix controls across both modes. The field widgets
use `ItemDropperFieldLayout.constrainContent` to center the input while letting
taller content expand. Single-select reserves the suffix width in its text
decoration. Multi-select reserves that same width only on the first row of chips.

Fields can fill bounded parent constraints and popups can use a separate width.
Larger headers and active highlight styles can increase the automatic row
height. `itemHeight` sets an exact popup row extent independently of field
height. `maxDropdownHeight` limits the entire popup.
`ItemDropperState.buildDropdownOverlay` anchors the popup to the field and
uses `ItemDropperSearchLifecycle.popupMessage` to choose between a status
message and the filtered list. Both modes supply their own selection and
deletion callbacks. `DropdownPopup` renders the rows or message and uses
the configured retry label for search errors.
Rendering, popup sizing and keyboard scrolling use the same resolved row height.
The field width wrapper supports intrinsic sizing for explicitly sized fields
and keeps the same child structure when switching width modes.
Position calculations use measured field geometry and safe screen/keyboard
insets. Above-field popups attach their lower edge to the field. The shared
state checks placement after layout when viewport, direction or field styles
change. Single-select also checks configured width changes. Multi-select
remeasures chips when the actual field width changes.

Clear, arrow, search and chip removal controls use the scaled field content
height clamped to 24–48 logical pixels. Chip removal has matching semantic
and pointer bounds, including its blank corners.
Narrow chips stack their label and removal control. Theme colors, localized
labels, expanded/collapsed field state and RTL behavior are shared.

## Controllers, forms and internal components

Controller commands do nothing when unattached or disposed. Disposing twice is
safe; attachment after disposal is ignored and leaves the controller inactive.
Sharing one between active dropdowns throws. Deferred attachment checks prevent
an old handoff from taking ownership.
Form reset replaces the editor subtree to clear unfinished text, focus and popups;
ordinary edits retain it. Public controllers survive form reset and reattach.

Widgets construct and own their internal helpers directly. The public
`ItemDropperTestHooks` offers one narrow app-level test seam for replacing or
observing keyboard navigation; the former broad dependency factory bundles are
gone. Search policies, row builders, decorations and controllers provide
application customization. Other internal helpers can be tested through their
own constructors; widget tests observe rendered results, focus and public
callbacks.
Memo validation and selection versions keep filtering current after source and
selection updates. Popup composition calls the row renderer and overlay builder
directly. Add-action dispatch returns a handled flag and sends accepted choices
through its callback. Cache compatibility and invalidation APIs are removed.

## Tester and verification

Each demo owns its selections/settings; shared fixtures stay immutable. Demos
construct the package widgets directly, using their shared options and defaults.
The page only arranges demos and opens dialogs. Theme/window settings remain
app-wide.
Demo columns wrap to fit the viewport while keeping their child structure stable,
so narrowing or widening the window preserves selections and control settings.
The controller/form dialog puts commands beside the fields so popup placement
does not block them; narrow layouts use tooltip-labeled icon buttons.

From the repository root:

```bash
./tool/test_all.sh
flutter analyze
```

The runner executes tester tests, package tests (including goldens), and every
test under `integration_test/`. Native integration targets the host desktop by
default; pass a device ID as the first argument to select another native target.
All suites are attempted and summarized, with a nonzero exit status on failure.
`FLUTTER` can point to a specific Flutter executable. Golden baselines are never
updated by the runner.

Tests cover selection, lifecycle, remote requests, scrolling, layout, custom
search/styling and accessibility. Guideline checks cover labels, Android/iOS targets
and light/dark text contrast. Generated API files under `doc/api` are build
output and are not committed.

The following widget regressions exercise public UI events rather than only
testing the underlying controllers:

| Regression | Test file under `packages/item_dropper/test/` | Covered behavior |
| --- | --- | --- |
| B2: accent-folded add rows | [search/add_row_folding_test.dart](packages/item_dropper/test/search/add_row_folding_test.dart) | Both dropdowns suppress "Add cafe" for Café with no policy or folding enabled; an explicit folding opt-out allows it |
| B6: controlled drafts | [single_item_dropper_value_sync_test.dart](packages/item_dropper/test/single_item_dropper_value_sync_test.dart) | Null and existing selections preserve draft text and caret through parent rebuilds, including `onSearchChanged`; actual parent selection changes replace the draft silently |
| B7: click-away validation | [single/single_select_blur_test.dart](packages/item_dropper/test/single/single_select_blur_test.dart) | Partial/unmatched drafts restore Apple without a selection callback; empty text clears and an exact Banana match commits |
| Filtered pointer selection | [single/filtered_number_selection_test.dart](packages/item_dropper/test/single/filtered_number_selection_test.dart) | Number 10 remains the clicked result across pointer-down and a frame, in controlled and uncontrolled modes |
| Escape during editing | [single/single_select_escape_test.dart](packages/item_dropper/test/single/single_select_escape_test.dart) | Escape restores the committed selection after partial typing |

Both `test/flutter_test_config.dart` files enable `LeakTesting` for widget tests,
so the widget suites above check tracked Flutter disposables for leaks. Each
suite declares `leak_tracker_flutter_testing` as a development dependency.
Framework test-helper allocations are excluded using
`withIgnored(createdByTestHelpers: true)`; application widget allocations remain
tracked. Leak reports fail the test file during teardown. Dispose test-owned
controllers/focus nodes with `addTearDown`, and unmount widget trees when checking
their cleanup. Plain `test` cases do not receive widget-test leak tracking.

Tooltip assertions use `test/support/material_tooltip_finder.dart` where needed.
Flutter's built-in finder still checks the SDK Tooltip type for tooltips excluded
from semantics; the helper recognizes `material_ui` tooltips directly.

`packages/item_dropper/test/dropdown_golden_test.dart` captures both popup modes,
selected chips and accent-folded match highlighting in light and dark themes.
The four PNG baselines use a fixed surface/pixel density, deterministic cursor
and Roboto/Material Icons bundled with the active Flutter SDK. Compare using the
same Flutter SDK and rendering platform as the baselines. Run the test normally
to compare images. To accept an intentional visual change, regenerate and inspect
the PNG diff:

```bash
flutter test packages/item_dropper/test/dropdown_golden_test.dart --update-goldens
```

Native integration tests start through `main()`, including normal desktop
window initialization at 1800 by 1362, without a test viewport override.
Every workflow unmounts its widget tree during teardown, including after failures.
Unexpected missed taps fail the native suite. The disabled-field negative check
explicitly verifies its disabled state before sending an intentionally ignored tap.

`dropdown_workflow_test.dart` registers the scenarios in one native test host,
avoiding app relaunches between scenario modules.

| Integration entry point/module | Workflows |
| --- | --- |
| `dropdown_workflow_test.dart` | Single/multi selection, invalid-draft click-away, clear and theme changes |
| `workflows/desktop_workflows.dart` | Filtered Number 10 pointer selection; arrow navigation, submission, Escape and Tab; group headers; controller commands, form validation/save/reset; single/multi add actions; chip removal; source deletion cancel/confirm/refill; disabled choices/fields; selection limits; long-list scrolling; desktop resizing; optional typing and dialog cleanup |
| `workflows/search_workflows.dart` | Accent and highlight controls in both dialog previews; single/multi remote loading, error feedback, same-query Retry, stale-response rejection and completion after dismissal |

The remote workflows mount public dropdowns in a test-only screen in the native
window. Controlled loader Futures make response order and failures deterministic;
the real widgets handle focus, overlays, debouncing, retries and selection. These
tests do not depend on a live server or replace internal collaborators. Flutter's
integration binding delivers pointer, keyboard and text-input events; submission
uses the text-input action delivered by the platform for Enter. On macOS, Tab
also delivers the native text-input selector, which a simulated raw key cannot
produce through the host IME.

Narrow-window coverage at widths of 360 and 800, including state preservation
across resizing, stays in `test/responsive_layout_test.dart`. The all-tests runner
includes every integration file. To run only the integration suite on a configured target:

```bash
flutter test integration_test -d macos
```
