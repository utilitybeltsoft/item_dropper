import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/utils/item_dropper_popup_item_builder.dart';

const _header = ItemDropperGroupHeader(label: 'Café group');
const _row = ItemDropperItem(value: 'a', label: 'Café café');
const _decomposed = ItemDropperItem(value: 'b', label: 'Cafe\u0301 cafe\u0301');
const _disabled = ItemDropperItem(
  value: 'c',
  label: 'Café disabled',
  isEnabled: false,
);
const _emoji = ItemDropperItem(value: 'd', label: '👩🏽‍💻 Café');
const List<ItemDropperRow<String>> _rows = [
  _header,
  _row,
  _decomposed,
  _disabled,
  _emoji,
];

List<TextSpan> _matches(Text text) => (text.textSpan! as TextSpan).children!
    .cast<TextSpan>()
    .where((span) => span.style != null)
    .toList();

Widget _dropdown(
  bool multi,
  ItemDropperSearch<String>? search, {
  List<ItemDropperRow<String>> items = _rows,
  ValueChanged<List<ItemDropperItem<String>>>? onChanged,
  Widget Function(BuildContext, ItemDropperItem<String>, bool)? builder,
  ItemDropperItem<String>? Function(String)? onAdd,
}) => multi
    ? MultiItemDropper<String>(
        items: items,
        typingMode: ItemDropperTypingMode.typing,
        search: search,
        onChanged: onChanged ?? (_) {},
        popupItemBuilder: builder,
        onAddItem: onAdd,
        sizing: ItemDropperSizing(width: 220, maxDropdownHeight: 500),
      )
    : SingleItemDropper<String>(
        items: items,
        typingMode: ItemDropperTypingMode.typing,
        search: search,
        onChanged: (item) => onChanged?.call(item == null ? [] : [item]),
        popupItemBuilder: builder,
        onAddItem: onAdd,
        sizing: ItemDropperSizing(width: 220, maxDropdownHeight: 500),
      );

void main() {
  for (final multi in [false, true]) {
    for (final direction in TextDirection.values) {
      testWidgets(
        'opt-in highlights preserve labels, semantics and selection: multi=$multi $direction',
        (tester) async {
          var policy = const ItemDropperSearch<String>(
            foldDiacritics: true,
            retainGroupHeaders: true,
            highlightMatches: false,
          );
          late StateSetter rebuild;
          final changes = <List<ItemDropperItem<String>>>[];
          await tester.pumpWidget(
            MaterialApp(
              home: Directionality(
                textDirection: direction,
                child: Scaffold(
                  body: StatefulBuilder(
                    builder: (_, setState) {
                      rebuild = setState;
                      return _dropdown(
                        multi,
                        policy,
                        onChanged: (items) => changes.add(List.of(items)),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
          await tester.enterText(find.byType(TextField), 'cafe');
          await tester.pumpAndSettle();
          expect(tester.widget<Text>(find.text(_row.label)).textSpan, isNull);
          rebuild(
            () => policy = const ItemDropperSearch(
              foldDiacritics: true,
              retainGroupHeaders: true,
              highlightMatches: true,
            ),
          );
          await tester.pumpAndSettle();
          final row = tester.widget<Text>(find.text(_row.label));
          expect(row.textSpan!.toPlainText(), _row.label);
          expect(row.overflow, TextOverflow.ellipsis);
          expect(_matches(row).map((span) => span.text), ['Café', 'café']);
          expect(
            _matches(row).every(
              (span) =>
                  span.style!.fontWeight == FontWeight.bold &&
                  span.style!.decoration == TextDecoration.underline,
            ),
            isTrue,
          );
          expect(
            _matches(tester.widget<Text>(find.text(_decomposed.label)))
                .map((span) => span.text),
            ['Cafe\u0301', 'cafe\u0301'],
          );
          expect(
            _matches(tester.widget<Text>(find.text(_emoji.label))).single.text,
            'Café',
          );
          expect(
            tester.widget<Text>(find.text(_header.label)).textSpan,
            isNull,
          );
          final disabled = tester.widget<Text>(find.text(_disabled.label));
          final scheme = Theme.of(tester.element(find.text(_disabled.label)))
              .colorScheme;
          expect(
            disabled.style!.color,
            scheme.onSurface.withValues(alpha: 0.38),
          );
          expect(_matches(disabled).single.style!.color, isNull);
          expect(find.bySemanticsLabel(_row.label), findsOneWidget);
          await tester.tap(find.text(_row.label));
          await tester.pumpAndSettle();
          expect(changes.single, [_row]);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('browsing and clearing remove emphasis: multi=$multi', (
      tester,
    ) async {
      const policy = ItemDropperSearch<String>(
        highlightMatches: true,
        foldDiacritics: true,
      );
      final controller = ItemDropperController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: multi
                ? MultiItemDropper<String>(
                    items: [_row],
                    typingMode: ItemDropperTypingMode.typing,
                    controller: controller,
                    search: policy,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(
                      width: 220,
                      maxDropdownHeight: 500,
                    ),
                  )
                : SingleItemDropper<String>(
                    items: [_row],
                    selectedItem: _row,
                    typingMode: ItemDropperTypingMode.typing,
                    controller: controller,
                    search: policy,
                    onChanged: (_) {},
                    sizing: ItemDropperSizing(
                      width: 220,
                      maxDropdownHeight: 500,
                    ),
                  ),
          ),
        ),
      );
      controller.open();
      await tester.pumpAndSettle();
      final label = find.descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              (widget.data ?? widget.textSpan?.toPlainText()) == _row.label,
        ),
      );
      expect(tester.widget<Text>(label).textSpan, isNull);
      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(label).textSpan, isNotNull);
      controller.clear();
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(label).textSpan, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'highlighting leaves custom builders and add actions untouched: multi=$multi',
      (tester) async {
        const policy = ItemDropperSearch<String>(
          highlightMatches: true,
          foldDiacritics: true,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: _dropdown(
                multi,
                policy,
                items: [_row],
                builder: (_, item, _) => Text('Custom ${item.label}'),
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'cafe');
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.text('Custom ${_row.label}')).textSpan,
          isNull,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: _dropdown(multi, policy, items: [], onAdd: (_) => null),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'Coffee');
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(find.text('Add "Coffee"')).textSpan, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    for (final remote in [false, true]) {
      testWidgets(
        'highlighting never filters custom/remote matches: multi=$multi remote=$remote',
        (tester) async {
          const item = ItemDropperItem(value: 'key', label: 'Unrelated label');
          final policy = ItemDropperSearch<String>(
            highlightMatches: true,
            foldDiacritics: true,
            debounce: Duration.zero,
            filter: remote ? null : (item, query) => item.value == query,
            load: remote ? (_) async => [item] : null,
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: _dropdown(multi, policy, items: remote ? [] : [item]),
              ),
            ),
          );
          await tester.enterText(find.byType(TextField), 'key');
          await tester.pumpAndSettle();
          expect(tester.widget<Text>(find.text(item.label)).textSpan, isNull);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final dark in [false, true]) {
    for (final selected in [false, true]) {
      testWidgets(
        'match styles merge without replacing row typography: dark=$dark selected=$selected',
        (tester) async {
          const override = TextStyle(
            color: Colors.orange,
            fontWeight: FontWeight.w900,
            decoration: TextDecoration.lineThrough,
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? ThemeData.dark() : ThemeData.light(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => ItemDropperPopupItemBuilder.build(
                    context,
                    _row,
                    selected,
                    searchText: 'cafe',
                    popupTextStyle: const TextStyle(
                      fontSize: 17,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 1,
                    ),
                    search: const ItemDropperSearch<String>(
                      highlightMatches: true,
                      foldDiacritics: true,
                      matchHighlightStyle: override,
                    ),
                  ),
                ),
              ),
            ),
          );
          final row = tester.widget<Text>(find.text(_row.label));
          expect(row.style!.fontSize, 17);
          expect(row.style!.fontStyle, FontStyle.italic);
          expect(row.style!.letterSpacing, 1);
          expect(_matches(row).every((span) => span.style == override), isTrue);
          expect(
            row.style!.color,
            selected
                ? Theme.of(tester.element(find.text(_row.label)))
                      .colorScheme
                      .onSecondaryContainer
                : Theme.of(tester.element(find.text(_row.label)))
                      .colorScheme
                      .onSurface,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final multi in [false, true]) {
    testWidgets(
      'built-in search folds and highlights by default: multi=$multi',
      (tester) async {
        const row = ItemDropperItem(value: 'cafe', label: 'Café');
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: _dropdown(multi, null, items: const [row])),
          ),
        );
        await tester.enterText(find.byType(TextField), 'cafe');
        await tester.pumpAndSettle();
        final text = tester.widget<Text>(find.text('Café'));
        expect(text.textSpan, isNotNull);
        expect(_matches(text), hasLength(1));
        expect(_matches(text).single.style!.fontWeight, FontWeight.bold);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
