import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 'apple', label: 'Apple'),
  ItemDropperItem(value: 'cafe', label: 'Café'),
  ItemDropperItem(value: 'cafeteria', label: 'Cafeteria'),
];

void main() {
  setUpAll(() async {
    // Use the fonts shipped with this Flutter SDK, independent of host fonts.
    final configFile = File('.dart_tool/package_config.json').absolute;
    final config =
        jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;
    final flutter = (config['packages'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .singleWhere((package) => package['name'] == 'flutter');
    final fonts = configFile.uri
        .resolve('${flutter['rootUri']}/')
        .resolve('../../bin/cache/artifacts/material_fonts/');
    for (final entry in {
      'Roboto': ['Roboto-Regular.ttf', 'Roboto-Bold.ttf'],
      'MaterialIcons': ['MaterialIcons-Regular.otf'],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final file in entry.value) {
        loader.addFont(
          File.fromUri(fonts.resolve(file))
              .readAsBytes()
              .then(ByteData.sublistView),
        );
      }
      await loader.load();
    }
  });
  for (final brightness in Brightness.values) {
    for (final multiPopup in [false, true]) {
      testWidgets('dropdown golden: ${brightness.name} multiPopup=$multiPopup', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetDevicePixelRatio);
        final previousShadows = debugDisableShadows;
        debugDisableShadows = false;
        try {
          EditableText.debugDeterministicCursor = true;
          addTearDown(() => EditableText.debugDeterministicCursor = false);
          addTearDown(() async {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          });
          await tester.binding.setSurfaceSize(const Size(640, 420));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                useMaterial3: true,
                fontFamily: 'Roboto',
                colorScheme: ColorScheme.fromSeed(
                  seedColor: Colors.blue,
                  brightness: brightness,
                ),
              ),
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Single selection'),
                      SingleItemDropper<String>(
                        items: _items,
                        onChanged: (_) {},
                        typingMode: ItemDropperTypingMode.typing,
                        sizing: const ItemDropperSizing(width: 360),
                        onAddItem: (text) =>
                            ItemDropperItem(value: text, label: text),
                      ),
                      const SizedBox(height: 24),
                      const Text('Multiple selections'),
                      MultiItemDropper<String>(
                        items: _items,
                        selectedItems: [_items.first],
                        onChanged: (_) {},
                        typingMode: ItemDropperTypingMode.typing,
                        sizing: const ItemDropperSizing(width: 360),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final field = find.byType(TextField).at(multiPopup ? 1 : 0);
          await tester.tap(field);
          await tester.enterText(field, 'cafe');
          await tester.pumpAndSettle();
          expect(find.text('Café'), findsOneWidget);
          expect(find.byKey(const ValueKey('follower_360.0')), findsOneWidget);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/dropdown_${brightness.name}_${multiPopup ? 'multi' : 'single'}.png',
            ),
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        } finally {
          debugDisableShadows = previousShadows;
        }
      });
    }
  }
}
