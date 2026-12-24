import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper_demo/main.dart' as app;
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

Future<Window?> startTester(WidgetTester tester) async {
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
  final startup = app.main();
  await tester.pumpAndSettle();
  await startup;
  if (app.supportsWindowManagerOnPlatform(
    defaultTargetPlatform,
    isWeb: kIsWeb,
  )) {
    final window = WindowManager.instance.getCurrent();
    expect(
      window,
      isNotNull,
      reason: 'Desktop integration must initialize the normal tester window.',
    );
    return window;
  }
  return null;
}

Finder get popup => find.byWidgetPredicate(
  (widget) =>
      widget is CompositedTransformFollower &&
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('follower_'),
  description: 'dropdown popup',
);
Finder row(String label) =>
    find.descendant(of: popup, matching: find.text(label));
Finder input(Finder dropdown) =>
    find.descendant(of: dropdown, matching: find.byType(TextField));
Finder demo(String key, Type type) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(type));
Finder control(Finder dropdown, IconData icon) =>
    find.descendant(of: dropdown, matching: find.byIcon(icon));
Finder tooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is Tooltip && widget.message == message,
);

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> open(WidgetTester tester, Finder dropdown) =>
    tap(tester, input(dropdown));
Future<void> type(WidgetTester tester, Finder dropdown, String text) async {
  await tester.enterText(input(dropdown), text);
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String label) =>
    tap(tester, row(label));
Future<void> command(WidgetTester tester, String key) =>
    tap(tester, find.byKey(ValueKey(key)));

/// Deliver both the key and macOS's native text-input selector for Tab.
/// A raw simulated key alone cannot invoke the host IME's selector callback.
Future<void> pressTab(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.textInput.name,
      SystemChannels.textInput.codec.encodeMethodCall(
        const MethodCall('TextInputClient.performSelectors', [
          -1,
          ['insertTab:'],
        ]),
      ),
      (_) {},
    );
  }
  await tester.pumpAndSettle();
}
