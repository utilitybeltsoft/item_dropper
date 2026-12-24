import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';

const _border = BoxDecoration(border: Border.fromBorderSide(BorderSide()));
const _items = [ItemDropperItem(value: 1, label: 'One')];
void main() {
  for (final multi in [false, true]) {
    for (final enabled in [false, true]) {
      testWidgets(
        'only visible field is a tap target: multi=$multi enabled=$enabled',
        (tester) async {
          final controller = ItemDropperController();
          addTearDown(controller.dispose);
          final dropdown = multi
              ? MultiItemDropper<int>(
                  items: _items,
                  onChanged: (_) {},
                  enabled: enabled,
                  controller: controller,
                  typingMode: ItemDropperTypingMode.browse,
                  sizing: ItemDropperSizing(width: 300),
                  style: ItemDropperStyle(fieldDecoration: _border),
                )
              : SingleItemDropper<int>(
                  items: _items,
                  onChanged: (_) {},
                  enabled: enabled,
                  controller: controller,
                  typingMode: ItemDropperTypingMode.browse,
                  sizing: ItemDropperSizing(width: 300),
                  style: ItemDropperStyle(fieldDecoration: _border),
                );
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(body: Center(child: dropdown)),
            ),
          );
          await tester.pumpAndSettle();
          final field = find.byWidgetPredicate(
            (w) => w is Container && w.decoration == _border,
          );
          final bounds = tester.getRect(field);
          expect(tester.getRect(find.byWidget(dropdown)), bounds);
          final input = tester.widget<TextField>(find.byType(TextField));
          for (final outside in [
            bounds.topCenter - const Offset(0, 2),
            bounds.bottomCenter + const Offset(0, 2),
          ]) {
            await tester.tapAt(outside);
            await tester.pumpAndSettle();
            expect(find.byType(CompositedTransformFollower), findsNothing);
            expect(input.focusNode!.hasFocus, isFalse);
          }
          // The field reserves a tap area around the text inside its visible border.
          for (final inside in [
            bounds.topCenter + const Offset(0, 3),
            bounds.bottomCenter - const Offset(0, 3),
          ]) {
            await tester.tapAt(inside);
            await tester.pumpAndSettle();
            expect(
              find.byType(CompositedTransformFollower),
              enabled ? findsOneWidget : findsNothing,
            );
            expect(input.focusNode!.hasFocus, enabled);
            controller.close();
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
