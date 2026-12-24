import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:item_dropper/item_dropper.dart' show itemDropperVersion;
import 'package:window_manager/window_manager.dart';

import 'async_search_demo.dart';
import 'form_integration_demo.dart';
import 'search_features_demo.dart';
import 'sizing_demo.dart';

import 'demos/selection_demos.dart';
import 'demos/add_item_demos.dart';
import 'demos/typography_demo.dart';
import 'demos/enabled_dropdown_demo.dart';
import 'demos/delete_items_demo.dart';
import 'demos/disabled_items_demo.dart';
import 'demos/decoration_demo.dart';
import 'demos/optional_search_demo.dart';

bool supportsWindowManagerOnPlatform(
  TargetPlatform platform, {
  required bool isWeb,
}) =>
    !isWeb &&
    (platform == TargetPlatform.windows ||
        platform == TargetPlatform.macOS ||
        platform == TargetPlatform.linux);

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
  if (!supportsWindowManagerOnPlatform(defaultTargetPlatform, isWeb: kIsWeb)) {
    return;
  }

  try {
    // The Windows runner shows its window only after rendering the first frame.
    if (defaultTargetPlatform == TargetPlatform.windows) {
      await binding.waitUntilFirstFrameRasterized;
    }
    final window = WindowManager.instance.getCurrent();
    if (window == null) {
      debugPrint('Could not find the tester window.');
      return;
    }
    window
      ..titleBarStyle = TitleBarStyle.normal
      ..setSize(const Size(1800, 1362).toNative(), false)
      ..center()
      ..backgroundColor = Colors.transparent.toNative()
      ..isVisibleInTaskbar = true
      ..show()
      ..focus();
  } catch (error) {
    debugPrint('Could not initialize the tester window: $error');
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _darkTheme = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ItemDropper Tester v$itemDropperVersion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: _darkTheme ? ThemeMode.dark : ThemeMode.light,
      home: DropdownTestPage(
        darkTheme: _darkTheme,
        onThemeChanged: (value) => setState(() => _darkTheme = value),
      ),
    );
  }
}

class DropdownTestPage extends StatelessWidget {
  const DropdownTestPage({
    super.key,
    this.darkTheme = false,
    this.onThemeChanged,
  });
  final bool darkTheme;
  final ValueChanged<bool>? onThemeChanged;

  void _open(BuildContext context, Widget demo) =>
      showDialog<void>(context: context, builder: (_) => demo);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('ItemDropper Tester'),
      actions: [
        if (onThemeChanged != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Dark theme'),
              Semantics(
                label: 'Dark theme',
                child: Switch(
                  key: const ValueKey('testerDarkTheme'),
                  value: darkTheme,
                  onChanged: onThemeChanged,
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
      ],
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 2000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  const Text(
                    'Dropdown Widget Test Suite',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'v$itemDropperVersion',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Test various dropdown scenarios with different data sizes and types',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => _open(context, const OptionalSearchDemo()),
                    icon: const Icon(Icons.search),
                    label: const Text('Try optional search in a dialog'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _open(context, const SizingDemo()),
                    icon: const Icon(Icons.height),
                    label: const Text('Try dropdown sizing'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _open(context, const FormIntegrationDemo()),
                    icon: const Icon(Icons.checklist),
                    label: const Text('Try controllers and form validation'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _open(context, const SearchFeaturesDemo()),
                    icon: const Icon(Icons.manage_search),
                    label: const Text('Try search features'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _open(context, const AsyncSearchDemo()),
                    icon: const Icon(Icons.cloud_download_outlined),
                    label: const Text('Try async search'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 32.0;
                  const minimumColumnWidth = 360.0;
                  final columnCount =
                      ((constraints.maxWidth + gap) /
                              (minimumColumnWidth + gap))
                          .floor()
                          .clamp(1, 4);
                  final columnWidth =
                      (constraints.maxWidth - gap * (columnCount - 1)) /
                      columnCount;
                  // Keep the same child structure across breakpoints so resizing
                  // preserves each demo's selection, focus and settings.
                  final columns = [
                    _DemoColumn(
                      children: [
                        fruitDemo(),
                        numberDemo(),
                        countryDemo(),
                        largeListDemo(),
                        statesDemo(),
                      ],
                    ),
                    _DemoColumn(
                      children: [
                        limitedSelectionDemo(),
                        groupedCitiesDemo(),
                        const AddSingleDemo(),
                        const AddMultiDemo(),
                        const TypographyDemo(),
                      ],
                    ),
                    const _DemoColumn(
                      children: [
                        EnabledDropdownDemo(),
                        DeleteItemsDemo(),
                        DisabledItemsDemo(),
                      ],
                    ),
                    const DecorationDemo(),
                  ];
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final column in columns)
                        SizedBox(width: columnWidth, child: column),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DemoColumn extends StatelessWidget {
  const _DemoColumn({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: 32),
        children[i],
      ],
    ],
  );
}
