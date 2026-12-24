# Item Dropper

Flutter single- and multi-select dropdowns with local search,
[asynchronous loading and remote search](packages/item_dropper/README.md#asynchronous-loading-and-remote-search),
chips, keyboard support and theme-aware styling. This repository contains the
package and its tester app.

- [Package usage](packages/item_dropper/README.md)
- [Configuration reference](packages/item_dropper/doc/configuration.md)
- [3.0.0 release notes](packages/item_dropper/CHANGELOG.md)
- [Architecture](ARCHITECTURE.md)

## Run the tester

The tester requires Flutter 3.50+ and Dart 3.14+ for `window_manager`.
The library and standalone example support Flutter 3.47+ and Dart 3.13+.
All three use `material_ui: ^1.14.0` for Material widgets and styling types.

From this repository folder:

```bash
flutter pub get
flutter run
```

For macOS, use `flutter run -d macos`. The version beside **Dropdown Widget Test
Suite** applies to the tester, the package and the example.

The tester includes:

- Single/multi-select, add/delete, disabled, styling and large-list examples.
- **Dark theme** in the app bar, preserving current selections.
- **Try search features** for accent matching and highlighting.
- **Try async search** to search U.S. states in either selection mode. Adjust
  the simulated network delay and debounce time, watch the request count, then
  enable **Fail next request** and open the dropdown to try **Retry**. The
  simulation runs offline.
- **Try dropdown sizing** to preview single- and multi-select fields. Adjust
  **Base content height** from 24 to 48 to compare chip heights at the same
  font size. Change the field width or enable **Popup width override** to try
  a wider popup. The preview inherits the app's text scaling.
- **Try controllers and form validation** for open/close/focus/clear, validation,
  saving and resetting unfinished searches. Commands sit beside the fields so
  an open popup leaves them reachable; narrow layouts use icons with tooltips.

Each demo owns its settings and selections. Shared sample data stays unchanged;
changing one demo does not rebuild the others.
The page wraps its demo columns to fit narrower windows; resizing preserves
selections and settings instead of squeezing all four columns together.

## Run all tests

```bash
./tool/test_all.sh
```

This runs all tester tests, package tests (including golden comparisons and leak
tracking), and native integration tests. Integration uses the host desktop target
by default. Select another native target with `./tool/test_all.sh DEVICE_ID`
(see `flutter devices`). The script works from any directory, attempts every
suite, prints a summary, and exits nonzero if any suite fails. Set `FLUTTER` to
the Flutter executable path when needed. Golden baselines are compared as committed.
Native workflows cover pointer and keyboard selection, controllers/forms,
add/delete/disabled items, limits, scrolling/resizing, search options and remote
loading/error/Retry behavior. Remote responses are controlled in test-only UI
fixtures, so the suite requires no external server. Desktop tests use normal
window startup; narrow layouts remain covered by widget tests.
Run `flutter analyze` from this folder for static checks. Accessibility tests cover
labels, mobile target sizes and light/dark text contrast. See the
[sizing guidelines](packages/item_dropper/README.md#sizing-and-accessibility)
for the effects of smaller controls and short rows.

## Package and example

Use `item_dropper: ^3.0.0` in your app. See the
[package README](packages/item_dropper/README.md) for both dropdown examples.
A smaller standalone app lives in [the example folder](packages/item_dropper/example).

### Check the package before publishing

From the repository root, run `./tool/check_package.sh` to analyze
`packages/item_dropper` with info-level lints treated as failures and check
formatting without rewriting files.

For a local preview of pub.dev's static analysis score, run
`./tool/check_package.sh --pana`. This also runs [Pana](https://pub.dev/packages/pana)
on a temporary copy that includes uncommitted source changes. It requires
network access and Python 3, skips Dartdoc, and exits unsuccessfully if the
static analysis section loses points. Neither command publishes the package.

[Source and issues](https://github.com/utilitybeltsoft/item_dropper) ·
[pub.dev](https://pub.dev/packages/item_dropper) ·
[MIT license](packages/item_dropper/LICENSE)
