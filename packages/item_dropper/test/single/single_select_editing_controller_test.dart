import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/single/single_select_editing_controller.dart';

const apple = ItemDropperItem(value: 'a', label: 'Apple');
const banana = ItemDropperItem(value: 'b', label: 'Banana');

void main() {
  test(
    'validating a duplicate label preserves the explicitly chosen value',
    () {
      const duplicate = ItemDropperItem(value: 'other', label: 'Apple');
      final changes = <ItemDropperItem<String>?>[];
      final editing = SingleSelectEditingController<String>(
        onChanged: changes.add,
      );
      addTearDown(editing.dispose);
      editing.choose(duplicate);
      editing.textController.text = ' APPLE ';
      editing.validateInput(' APPLE ', [apple, duplicate]);
      expect(editing.selectedItem, duplicate);
      expect(editing.textController.text, duplicate.label);
      expect(changes, [duplicate]);
      expect(editing.textController.selection.baseOffset, 0);
    },
  );

  test('typing preserves the committed selection until validation', () {
    final changes = <ItemDropperItem<String>?>[];
    final editing = SingleSelectEditingController<String>(
      selectedItem: apple,
      onChanged: changes.add,
    );
    addTearDown(editing.dispose);
    editing.textController.text = 'Banana';
    editing.isUserEditing = true;
    expect(editing.selectedItem, apple);
    expect(changes, isEmpty);
    editing.validateInput('Banana', [apple, banana]);
    expect(editing.selectedItem, apple);
    expect(editing.textController.text, 'Banana');
    editing.isUserEditing = false;
    editing.validateInput('Banana', [apple, banana]);
    expect(editing.selectedItem, banana);
    expect(changes, [banana]);
  });

  for (final initial in [null, apple]) {
    test('clear ends editing with initial selection ${initial?.label}', () {
      final changes = <ItemDropperItem<String>?>[];
      final editing = SingleSelectEditingController<String>(
        selectedItem: initial,
        onChanged: changes.add,
      );
      addTearDown(editing.dispose);
      editing.textController.text = 'Ban';
      editing.isUserEditing = true;
      editing.textController.addListener(() {
        expect(editing.isUserEditing, isFalse);
      });

      editing.clear();

      expect(editing.textController.text, isEmpty);
      expect(editing.isUserEditing, isFalse);
      expect(editing.selectedItem, isNull);
      expect(changes, [if (initial != null) null]);
    });
  }

  test('blank input clears the field silently when nothing is selected', () {
    final changes = <ItemDropperItem<String>?>[];
    final editing = SingleSelectEditingController<String>(
      onChanged: changes.add,
    );
    addTearDown(editing.dispose);
    editing.textController.text = ' ';

    editing.validateInput(editing.textController.text, [apple]);

    expect(editing.textController.text, isEmpty);
    expect(editing.selectedItem, isNull);
    expect(changes, isEmpty);
  });

  test('cancelEditing restores the committed label without notifying', () {
    final changes = <ItemDropperItem<String>?>[];
    final editing = SingleSelectEditingController<String>(
      selectedItem: apple,
      onChanged: changes.add,
    );
    addTearDown(editing.dispose);
    editing.textController.text = 'Ap';
    editing.isUserEditing = true;

    editing.cancelEditing();

    expect(editing.selectedItem, apple);
    expect(editing.textController.text, 'Apple');
    expect(editing.textController.selection.baseOffset, 5);
    expect(editing.isUserEditing, isFalse);
    expect(changes, isEmpty);
  });

  test(
    'parent updates change selection and text without emitting user changes',
    () {
      final changes = <ItemDropperItem<String>?>[];
      final editing = SingleSelectEditingController<String>(
        selectedItem: apple,
        onChanged: changes.add,
      );
      addTearDown(editing.dispose);
      editing.isUserEditing = true;
      expect(editing.syncSelection(banana), isTrue);
      expect(editing.selectedItem, banana);
      expect(editing.textController.text, 'Banana');
      expect(editing.textController.selection.baseOffset, 6);
      expect(editing.isUserEditing, isFalse);
      expect(editing.syncSelection(banana), isFalse);
      expect(editing.syncSelection(null), isTrue);
      expect(editing.textController.text, isEmpty);
      expect(changes, isEmpty);
    },
  );

  test('shorter explicit choices bypass backspace validation', () {
    const long = ItemDropperItem(value: 'long', label: 'Apple pie');
    final changes = <ItemDropperItem<String>?>[];
    final editing = SingleSelectEditingController<String>(
      selectedItem: long,
      onChanged: changes.add,
    );
    addTearDown(editing.dispose);
    editing.choose(apple);
    editing.validateInput('Apple', [long, apple]);
    expect(editing.selectedItem, apple);
    expect(editing.textController.text, 'Apple');
    expect(changes, [apple]);
  });

  test(
    'invalid text and partial backspace restore the committed selection',
    () {
      final editing = SingleSelectEditingController<String>(
        selectedItem: apple,
        onChanged: (_) {},
      );
      addTearDown(editing.dispose);
      editing.textController.text = 'App';
      editing.validateInput('App', [apple]);
      expect(editing.selectedItem, apple);
      expect(editing.textController.text, 'Apple');
      editing.textController.text = 'Unknown';
      editing.validateInput('Unknown', [apple]);
      expect(editing.selectedItem, apple);
      expect(editing.textController.text, 'Apple');
    },
  );

  test('synchronizing a parent echo during selection ends the draft', () {
    final changes = <ItemDropperItem<String>?>[];
    late SingleSelectEditingController<String> editing;
    editing = SingleSelectEditingController<String>(
      selectedItem: apple,
      onChanged: (item) {
        changes.add(item);
        editing.syncSelection(item);
      },
    );
    addTearDown(editing.dispose);
    editing.isUserEditing = true;
    editing.textController.text = 'Ban';
    editing.choose(banana);
    expect(editing.selectedItem, banana);
    expect(editing.textController.text, banana.label);
    expect(editing.isUserEditing, isFalse);
    expect(changes, [banana]);
  });
}
