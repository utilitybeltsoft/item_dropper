import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _items = [
  ItemDropperItem(value: 'a', label: 'Dialog Apple'),
  ItemDropperItem(value: 'b', label: 'Dialog Banana'),
];
final _popup = find.byWidgetPredicate(
  (w) =>
      w is CompositedTransformFollower &&
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('follower_'),
);

void main() {
  for (final multi in [false, true]) {
    for (final loading in [false, true]) {
      testWidgets(
        'pop an open dropdown dialog without leaving popup widgets: multi=$multi loading=$loading',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          final pending = Completer<List<ItemDropperItem<String>>>();
          final search = loading
              ? ItemDropperSearch<String>(
                  load: (_) => pending.future,
                  debounce: Duration.zero,
                )
              : null;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        content: multi
                            ? MultiItemDropper<String>(
                                items: _items,
                                controller: controller,
                                search: search,
                                onChanged: (_) {},
                                sizing: ItemDropperSizing(width: 240),
                              )
                            : SingleItemDropper<String>(
                                items: _items,
                                controller: controller,
                                search: search,
                                onChanged: (_) {},
                                sizing: ItemDropperSizing(width: 240),
                              ),
                      ),
                    ),
                    child: const Text('Open dialog'),
                  ),
                ),
              ),
            ),
          );
          final semantics = tester.ensureSemantics();
          try {
            await tester.tap(find.text('Open dialog'));
            await tester.pumpAndSettle();
            controller.open();
            await tester.pumpAndSettle();
            expect(_popup, findsOneWidget);
            Navigator.of(tester.element(find.byType(AlertDialog))).pop();
            if (loading) pending.complete(_items);
            for (var frame = 0; frame < 25; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
              expect(
                _popup,
                findsNothing,
                reason: 'Popup during dialog exit frame $frame',
              );
              expect(tester.takeException(), isNull);
            }
            expect(find.byType(AlertDialog), findsNothing);
            expect(controller.isAttached, isFalse);
            // The same controller must still work when a new dialog is opened.
            await tester.tap(find.text('Open dialog'));
            await tester.pumpAndSettle();
            controller.open();
            await tester.pumpAndSettle();
            expect(_popup, findsOneWidget);
            expect(controller.isAttached, isTrue);
            Navigator.of(tester.element(find.byType(AlertDialog))).pop();
            await tester.pumpAndSettle();
          } finally {
            semantics.dispose();
          }
        },
      );
    }
    for (final close in ['outside', 'arrow', 'escape']) {
      for (final lateFocus in [false, true]) {
        testWidgets(
          'dialog cancel leaves no popup widgets: multi=$multi close=$close lateFocus=$lateFocus',
          (tester) async {
            final controller = ItemDropperController();
            addTearDown(controller.dispose);
            FocusNode? dialogFocus;
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Choose fruit'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              multi
                                  ? MultiItemDropper<String>(
                                      items: _items,
                                      controller: controller,
                                      typingMode: ItemDropperTypingMode.browse,
                                      onChanged: (_) {},
                                      sizing: ItemDropperSizing(width: 240),
                                    )
                                  : SingleItemDropper<String>(
                                      items: _items,
                                      controller: controller,
                                      typingMode: ItemDropperTypingMode.browse,
                                      onChanged: (_) {},
                                      sizing: ItemDropperSizing(width: 240),
                                    ),
                              const SizedBox(
                                height: 30,
                                width: 240,
                                child: Center(child: Text('Blank area')),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.of(dialogContext).pop();
                                // A late callback can request focus while the exiting route is
                                // still mounted and its focus scope has not rebuilt yet.
                                if (lateFocus) dialogFocus!.requestFocus();
                              },
                              child: const Text('Cancel'),
                            ),
                          ],
                        ),
                      ),
                      child: const Text('Open dialog'),
                    ),
                  ),
                ),
              ),
            );
            await tester.tap(find.text('Open dialog'));
            await tester.pumpAndSettle();
            dialogFocus = tester
                .widget<TextField>(find.byType(TextField))
                .focusNode!;
            await tester.tap(find.byType(TextField));
            await tester.pumpAndSettle();
            expect(_popup, findsOneWidget);
            switch (close) {
              case 'outside':
                await tester.tap(find.text('Choose fruit'));
              case 'arrow':
                await tester.tap(find.byIcon(Icons.arrow_drop_up));
              case 'escape':
                await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            }
            await tester.pumpAndSettle();
            expect(_popup, findsNothing);
            await tester.tap(find.text('Cancel'));
            for (var frame = 0; frame < 25; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
              expect(
                _popup,
                findsNothing,
                reason: 'Popup during dialog exit frame $frame',
              );
              expect(find.byType(ListView), findsNothing);
              expect(tester.takeException(), isNull);
            }
            expect(find.byType(AlertDialog), findsNothing);
            expect(find.text('Open dialog').hitTestable(), findsOneWidget);
            expect(controller.isAttached, isFalse);
          },
          variant: TargetPlatformVariant({
            TargetPlatform.iOS,
            TargetPlatform.macOS,
          }),
        );
      }
    }
  }
}
