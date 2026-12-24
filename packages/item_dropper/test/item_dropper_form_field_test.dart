import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _apple = ItemDropperItem(value: 'a', label: 'Apple');
const _banana = ItemDropperItem(value: 'b', label: 'Banana');
const _items = [_apple, _banana];

void main() {
  for (final multi in [false, true]) {
    testWidgets('validation, save and editor reset: multi=$multi', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      Object? saved;
      var resets = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: multi
                  ? ItemDropperFormField<List<ItemDropperItem<String>>>(
                      initialValue: const [],
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (value) =>
                          value == null || value.isEmpty ? 'Required' : null,
                      onSaved: (value) => saved = value,
                      onReset: () => resets++,
                      editorBuilder: (field) => MultiItemDropper<String>(
                        items: _items,
                        typingMode: ItemDropperTypingMode.typing,
                        controller: controller,
                        selectedItems: field.value,
                        enabled: field.widget.enabled,
                        onChanged: field.didChange,
                        sizing: ItemDropperSizing(width: 300),
                      ),
                    )
                  : ItemDropperFormField<ItemDropperItem<String>>(
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (value) => value == null ? 'Required' : null,
                      onSaved: (value) => saved = value,
                      onReset: () => resets++,
                      editorBuilder: (field) => SingleItemDropper<String>(
                        items: _items,
                        typingMode: ItemDropperTypingMode.typing,
                        controller: controller,
                        selectedItem: field.value,
                        enabled: field.widget.enabled,
                        onChanged: field.didChange,
                        sizing: ItemDropperSizing(width: 300),
                      ),
                    ),
            ),
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Required'), findsOneWidget);
      final initialEditor = tester
          .widget<TextField>(find.byType(TextField))
          .controller;
      controller.open();
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('follower_300.0')),
          matching: find.text('Apple'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller,
        same(initialEditor),
      );
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      expect(saved, multi ? [_apple] : _apple);
      final before = tester
          .widget<TextField>(find.byType(TextField))
          .controller!;
      await tester.enterText(find.byType(TextField), 'unfinished');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller,
        same(before),
      );
      form.currentState!.reset();
      await tester.pumpAndSettle();
      final input = tester.widget<TextField>(find.byType(TextField));
      expect(input.controller, isNot(same(before)));
      expect(input.controller!.text, isEmpty);
      expect(input.focusNode!.hasFocus, isFalse);
      expect(find.byKey(const ValueKey('follower_300.0')), findsNothing);
      expect(find.text('Required'), findsNothing);
      expect(resets, 1);
      form.currentState!.save();
      expect(saved, multi ? <ItemDropperItem<String>>[] : null);
      // The caller-owned controller survives the editor replacement.
      controller.open();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('follower_300.0')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('single reset restores a nonempty initial value', (tester) async {
    final fieldKey = GlobalKey<FormFieldState<ItemDropperItem<String>>>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ItemDropperFormField<ItemDropperItem<String>>(
            key: fieldKey,
            initialValue: _apple,
            editorBuilder: (field) => SingleItemDropper<String>(
              items: _items,
              selectedItem: field.value,
              onChanged: field.didChange,
            ),
          ),
        ),
      ),
    );
    fieldKey.currentState!.didChange(_banana);
    await tester.pumpAndSettle();
    fieldKey.currentState!.reset();
    await tester.pumpAndSettle();
    expect(fieldKey.currentState!.value, _apple);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Apple',
    );
  });

  testWidgets(
    'nonempty initial value restored without notifying editor changes',
    (tester) async {
      final fieldKey =
          GlobalKey<FormFieldState<List<ItemDropperItem<String>>>>();
      var changes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ItemDropperFormField<List<ItemDropperItem<String>>>(
              key: fieldKey,
              initialValue: const [_apple],
              editorBuilder: (field) => MultiItemDropper<String>(
                items: _items,
                selectedItems: field.value,
                onChanged: (value) {
                  changes++;
                  field.didChange(value);
                },
              ),
            ),
          ),
        ),
      );
      fieldKey.currentState!.didChange([_banana]);
      await tester.pumpAndSettle();
      fieldKey.currentState!.reset();
      await tester.pumpAndSettle();
      expect(fieldKey.currentState!.value, [_apple]);
      expect(
        tester
            .widget<MultiItemDropper<String>>(
              find.byType(MultiItemDropper<String>),
            )
            .selectedItems,
        [_apple],
      );
      expect(changes, 0);
    },
  );

  testWidgets('custom forced error renders once and clears on parent update', (
    tester,
  ) async {
    final fieldKey = GlobalKey<FormFieldState<ItemDropperItem<String>>>();
    Widget build(String? error) => MaterialApp(
      home: Scaffold(
        body: ItemDropperFormField<ItemDropperItem<String>>(
          key: fieldKey,
          forceErrorText: error,
          validator: (_) => throw StateError('forced error bypasses validator'),
          errorBuilder: (_, error) => Text('Custom: $error'),
          editorBuilder: (field) => SingleItemDropper<String>(
            items: _items,
            selectedItem: field.value,
            onChanged: field.didChange,
          ),
        ),
      ),
    );
    await tester.pumpWidget(build('Server error'));
    expect(fieldKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Custom: Server error'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.liveRegion == true,
      ),
      findsWidgets,
    );
    await tester.pumpWidget(build(null));
    expect(find.text('Custom: Server error'), findsNothing);
  });

  testWidgets('disabled wrapper passes enabled state to the editor', (
    tester,
  ) async {
    final controller = ItemDropperController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ItemDropperFormField<ItemDropperItem<String>>(
            enabled: false,
            editorBuilder: (field) => SingleItemDropper<String>(
              items: _items,
              controller: controller,
              selectedItem: field.value,
              onChanged: field.didChange,
              enabled: field.widget.enabled,
            ),
          ),
        ),
      ),
    );
    controller.open();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SingleItemDropper<String>>(
            find.byType(SingleItemDropper<String>),
          )
          .enabled,
      isFalse,
    );
    expect(find.text('Apple'), findsNothing);
  });
}
