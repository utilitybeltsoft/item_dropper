import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _apple = ItemDropperItem(value: 'apple', label: 'Apple');
const List<ItemDropperRow<String>> _items = [
  ItemDropperGroupHeader(label: 'Fruit'),
  _apple,
  ItemDropperItem(value: 'banana', label: 'Banana'),
  ItemDropperItem(value: 'cherry', label: 'Cherry', isEnabled: false),
  ItemDropperItem(value: 'date', label: 'Date', isDeletable: true),
];

void main() {
  for (final multi in [false, true]) {
    for (final material3 in [false, true]) {
      testWidgets('theme defaults update live: multi=$multi M3=$material3', (
        tester,
      ) async {
        final light = ThemeData(
          useMaterial3: material3,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        );
        final dark = ThemeData(
          useMaterial3: material3,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: Brightness.dark,
          ),
        );
        var theme = light;
        var enabled = true;
        late StateSetter rebuild;
        final fieldKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return Theme(
                  data: theme,
                  child: Scaffold(
                    body: Center(
                      child: multi
                          ? MultiItemDropper<String>(
                              key: fieldKey,
                              items: _items,
                              selectedItems: [_apple],
                              typingMode: ItemDropperTypingMode.browse,
                              enabled: enabled,
                              onChanged: (_) {},
                              onDeleteItem: (_) {},
                              sizing: ItemDropperSizing(
                                width: 300,
                                maxDropdownHeight: 500,
                              ),
                            )
                          : SingleItemDropper<String>(
                              key: fieldKey,
                              items: _items,
                              selectedItem: _apple,
                              enabled: enabled,
                              onChanged: (_) {},
                              onDeleteItem: (_) {},
                              sizing: ItemDropperSizing(
                                width: 300,
                                maxDropdownHeight: 500,
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        BoxDecoration fieldDecoration() =>
            tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byKey(fieldKey),
                        matching: find.byWidgetPredicate(
                          (widget) =>
                              widget is Container &&
                              widget.decoration is BoxDecoration &&
                              (widget.decoration! as BoxDecoration).gradient !=
                                  null,
                        ),
                      ),
                    )
                    .decoration!
                as BoxDecoration;
        void expectField(ColorScheme scheme, Color border) {
          final decoration = fieldDecoration();
          expect((decoration.gradient! as LinearGradient).colors, [
            scheme.surface,
            scheme.surfaceContainerLow,
          ]);
          expect((decoration.border! as Border).top.color, border);
          expect(
            tester.widget<TextField>(find.byType(TextField)).style!.color,
            enabled
                ? scheme.onSurface
                : scheme.onSurface.withValues(alpha: 0.38),
          );
          if (multi) {
            final label = find.byWidgetPredicate(
              (widget) => widget is Text && widget.data == 'Apple',
            );
            expect(
              tester.widget<Text>(label).style!.color,
              enabled
                  ? scheme.onPrimaryContainer
                  : scheme.onSurface.withValues(alpha: 0.38),
            );
            expect(
              find.descendant(
                of: find.byKey(fieldKey),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Container &&
                      widget.decoration is BoxDecoration &&
                      (widget.decoration! as BoxDecoration).color ==
                          scheme.primaryContainer,
                ),
              ),
              findsOneWidget,
            );
          }
        }

        expectField(light.colorScheme, light.colorScheme.outline);
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        for (final current in [light, dark]) {
          rebuild(() => theme = current);
          await tester.pumpAndSettle();
          final scroll = tester
              .widget<ListView>(
                find.descendant(
                  of: find.byType(CompositedTransformFollower),
                  matching: find.byType(ListView),
                ),
              )
              .controller!;
          scroll.jumpTo(0);
          await tester.pumpAndSettle();
          final scheme = current.colorScheme;
          expectField(scheme, scheme.primary);
          expect(
            tester.widget<Text>(find.text('Banana')).style!.color,
            scheme.onSurface,
          );
          if (!multi) {
            final selectedLabel = find.byWidgetPredicate(
              (widget) => widget is Text && widget.data == 'Apple',
            );
            expect(
              tester.widget<Text>(selectedLabel).style!.color,
              scheme.onSecondaryContainer,
            );
          } else {
            expect(
              tester.widget<Icon>(find.byIcon(Icons.close)).color,
              scheme.onPrimaryContainer,
            );
          }
          // Rows follow the field height; scroll to inspect the lower rows too.
          scroll.jumpTo(scroll.position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(
            tester.widget<Text>(find.text('Cherry')).style!.color,
            scheme.onSurface.withValues(alpha: 0.38),
          );
          expect(
            tester.widget<Icon>(find.byIcon(Icons.delete_outline)).color,
            scheme.error,
          );
          expect(
            tester.widget<Icon>(find.byIcon(Icons.clear)).color,
            scheme.onSurfaceVariant,
          );
        }
        rebuild(() => enabled = false);
        await tester.pumpAndSettle();
        expectField(
          dark.colorScheme,
          dark.colorScheme.onSurface.withValues(alpha: 0.12),
        );
        expect(
          tester.widget<Icon>(find.byIcon(Icons.clear)).color,
          dark.colorScheme.onSurface.withValues(alpha: 0.38),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'explicit styling survives dark and disabled states: multi=$multi',
      (tester) async {
        const decoration = BoxDecoration(color: Colors.indigo);
        const chipDecoration = BoxDecoration(
          color: Colors.green,
          border: Border.fromBorderSide(
            BorderSide(color: Colors.pink, width: 3),
          ),
        );
        const style = TextStyle(color: Colors.amber, fontSize: 16);
        final fieldKey = GlobalKey();
        var enabled = true;
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return Scaffold(
                  body: multi
                      ? MultiItemDropper<String>(
                          key: fieldKey,
                          items: _items,
                          selectedItems: [_apple],
                          selectedChipDecoration: chipDecoration,
                          enabled: enabled,
                          onChanged: (_) {},
                          sizing: ItemDropperSizing(
                            width: 300,
                            maxDropdownHeight: 500,
                          ),
                          style: ItemDropperStyle(
                            fieldDecoration: decoration,
                            fieldTextStyle: style,
                            popupTextStyle: style,
                          ),
                        )
                      : SingleItemDropper<String>(
                          key: fieldKey,
                          items: _items,
                          selectedItem: _apple,
                          enabled: enabled,
                          onChanged: (_) {},
                          sizing: ItemDropperSizing(
                            width: 300,
                            maxDropdownHeight: 500,
                          ),
                          style: ItemDropperStyle(
                            fieldDecoration: decoration,
                            fieldTextStyle: style,
                            popupTextStyle: style,
                          ),
                        ),
                );
              },
            ),
          ),
        );
        for (final isEnabled in [true, false]) {
          rebuild(() => enabled = isEnabled);
          await tester.pumpAndSettle();
          expect(tester.widget<TextField>(find.byType(TextField)).style, style);
          expect(
            find.descendant(
              of: find.byKey(fieldKey),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Container &&
                    identical(widget.decoration, decoration),
              ),
            ),
            findsOneWidget,
          );
          if (multi) {
            if (isEnabled) {
              await tester.tap(
                find.byWidgetPredicate(
                  (widget) => widget is Text && widget.data == 'Apple',
                ),
              );
              await tester.pumpAndSettle();
            }
            expect(
              find.descendant(
                of: find.byKey(fieldKey),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Container &&
                      identical(widget.decoration, chipDecoration),
                ),
              ),
              findsOneWidget,
            );
          }
        }
      },
    );
  }
}
