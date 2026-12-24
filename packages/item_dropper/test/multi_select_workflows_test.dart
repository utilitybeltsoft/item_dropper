import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/common/item_dropper_interaction_host.dart';
import 'package:item_dropper/item_dropper.dart';
import 'package:item_dropper/src/common/item_dropper_search_controller.dart';
import 'package:item_dropper/src/multi/multi_select_chip_focus_node_controller.dart';
import 'package:item_dropper/src/multi/multi_select_highlight_policy.dart';
import 'package:item_dropper/src/multi/multi_select_interaction_controller.dart';
import 'package:item_dropper/src/multi/multi_select_selection_coordinator.dart';
import 'package:item_dropper/src/multi/multi_select_selection_manager.dart';

const apple = ItemDropperItem(value: 'a', label: 'Apple');
const banana = ItemDropperItem(value: 'b', label: 'Banana');
const addPear = ItemDropperAddAction(searchText: 'pear', label: 'Add "pear"');
const pear = ItemDropperItem(value: 'p', label: 'Pear');

class _CountingSearch extends ItemDropperSearchController<String> {
  _CountingSearch() : super(onChanged: () {});

  int requests = 0;

  @override
  void request(String query, ItemDropperSearch<String>? policy) {
    requests++;
    super.request(query, policy);
  }
}

// Exercise the owners directly, without a MultiItemDropper State.
class Harness
    implements
        ItemDropperInteractionHost<String>,
        MultiSelectInteractionModel<String>,
        MultiSelectSelectionCoordinatorHost<String> {
  bool enabled = true;
  ItemDropperTypingMode mode = ItemDropperTypingMode.searchButton;
  bool alive = true;
  int coordinatorRebuilds = 0;
  final notifications = <List<ItemDropperItem<String>>>[];
  final announcements = <String>[];
  final queries = <String>[];
  final sourceItems = <ItemDropperRow<String>>[apple, banana];
  final manager = MultiSelectSelectionManager<String>();
  final nodes = MultiSelectChipFocusNodeController();
  final search = _CountingSearch();
  late final keyboard = KeyboardNavigationManager<String>(
    onRequestRebuild: () {},
    onEscape: () {},
    onOpenDropdown: () {},
  );
  late final MultiSelectInteractionController<String> interaction =
      MultiSelectInteractionController<String>(
        chipNodes: nodes,
        host: this,
        model: this,
      );
  late final MultiSelectSelectionCoordinator<String> selection =
      MultiSelectSelectionCoordinator<String>(
        manager: manager,
        interaction: interaction,
        keyboard: keyboard,
        chipNodes: nodes,
        highlights: MultiSelectHighlightPolicy(),
        host: this,
      );
  @override
  List<ItemDropperRow<String>> get coordinatorFilteredItems => sourceItems
      .whereType<ItemDropperItem<String>>()
      .where((item) => !manager.isSelected(item))
      .toList();
  @override
  bool get coordinatorHasRemoteSource => false;
  @override
  ItemDropperLocalizations get coordinatorLocalizations =>
      ItemDropperLocalizations.english;
  @override
  ItemDropperItem<String>? Function(String)? coordinatorAddItem;
  @override
  void coordinatorRebuild(VoidCallback update) {
    coordinatorRebuilds++;
    update();
  }

  @override
  void coordinatorNotifySelection(List<ItemDropperItem<String>> items) =>
      notifications.add(items);
  @override
  void coordinatorAnnounce(String message) => announcements.add(message);
  @override
  void coordinatorMeasureField() {}
  @override
  bool get isMounted => alive;
  @override
  bool get isEnabled => enabled;
  @override
  bool get canOpenPopup => true;
  @override
  ItemDropperTypingMode get typingMode => mode;
  @override
  ItemDropperSearch<String>? get searchPolicy => null;
  @override
  ItemDropperSearchController<String> get searchController => search;
  @override
  void rebuild(VoidCallback update) => update();
  @override
  void requestRebuild() {}
  @override
  bool get isAtLimit => manager.isMaxReached();
  @override
  bool get filteredIsEmpty => false;
  @override
  void clearHighlights() => keyboard.clearHighlights();
  @override
  void searchChanged(String value) => queries.add(value);
  @override
  void removeChip(ItemDropperItem<String> item) => selection.removeChip(item);

  Harness() {
    selection.initialize([]);
  }
  void dispose() {
    alive = false;
    interaction.dispose();
    keyboard.dispose();
    nodes.dispose();
    search.dispose();
  }
}

void main() {
  testWidgets('popup reset jumps to the minimum only for a live session', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    final session = h.interaction;
    final scroll = session.scroll;
    expect(scroll.keepScrollOffset, isFalse);
    session.resetPopupToStart(); // No attached list yet.

    // Place content before the center so the minimum offset is below zero.
    const center = ValueKey('center');
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CustomScrollView(
          controller: scroll,
          center: center,
          slivers: const [
            SliverToBoxAdapter(child: SizedBox(height: 100)),
            SliverToBoxAdapter(key: center, child: SizedBox(height: 1500)),
          ],
        ),
      ),
    );
    final position = scroll.position;
    expect(position.minScrollExtent, lessThan(0));
    scroll.jumpTo(400);
    session.resetPopupToStart();
    expect(position.pixels, position.minScrollExtent);
    expect(position.isScrollingNotifier.value, isFalse);

    scroll.jumpTo(200);
    h.alive = false;
    session.resetPopupToStart();
    expect(position.pixels, 200);
    h.alive = true;
    session.dispose();
    session.resetPopupToStart();
    expect(position.pixels, 200);
  });

  testWidgets('field taps request results only when opening the popup', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    final interaction = h.interaction;
    interaction.focusAndOpen();
    expect(interaction.focus.isFocused, isTrue);
    expect(interaction.overlay.isShowing, isTrue);
    expect(h.search.requests, 1);

    // A closed popup can still have a focused field.
    interaction.hide();
    interaction.focusAndOpen();
    expect(interaction.overlay.isShowing, isTrue);
    expect(h.search.requests, 2);

    interaction.focusAndOpen();
    expect(h.search.requests, 2);
  });

  testWidgets('each focused edit requests results once, even when reopening', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    h.mode = ItemDropperTypingMode.typing;
    final interaction = h.interaction;
    interaction.focusAndOpen();
    expect(h.search.requests, 1);

    for (final query in ['app', 'ban']) {
      if (query == 'ban') interaction.hide();
      final before = h.search.requests;
      h.keyboard.hoverIndex = 0;
      interaction.text.text = query;
      interaction.queryChanged(query);
      expect(h.search.requests, before + 1);
      expect(h.keyboard.hoverIndex, -1);
      expect(interaction.overlay.isShowing, isTrue);
    }
    expect(h.queries, ['app', 'ban']);
  });

  testWidgets('closing cancels queued temporary typing activation', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    h.interaction.activateSearch();
    expect(h.interaction.typingEnabled, isTrue);
    h.interaction.dismiss();
    await tester.pump();
    expect(h.interaction.typingEnabled, isFalse);
    expect(h.interaction.overlay.isShowing, isFalse);
    expect(h.interaction.focus.isFocused, isFalse);
  });

  testWidgets('disposing cancels queued activation', (tester) async {
    final h = Harness();
    h.interaction.activateSearch();
    h.dispose();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('interaction reads live mode and reports only user queries', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    expect(h.interaction.typingEnabled, isFalse);
    h.mode = ItemDropperTypingMode.typing;
    expect(h.interaction.typingEnabled, isTrue);
    h.interaction.text.text = 'app';
    h.interaction.queryChanged('app');
    h.interaction.clearSearch();
    expect(h.queries, ['app']);
    h.enabled = false;
    h.interaction.focusAndOpen();
    h.interaction.queryChanged('blocked');
    expect(h.interaction.overlay.isShowing, isFalse);
    expect(h.queries, ['app']);
  });

  testWidgets('creating an item announces its label and focuses the field', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    h.coordinatorAddItem = (_) => pear;
    h.interaction.text.text = addPear.searchText;

    h.selection.toggle(addPear);

    expect(h.notifications, [
      [pear],
    ]);
    expect(h.announcements, [
      h.coordinatorLocalizations.formatItemSelected('Pear'),
    ]);
    expect(h.interaction.focus.isFocused, isTrue);
    expect(h.interaction.text.text, isEmpty);
  });

  testWidgets('creating the last item announces the limit and ends search', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    h.manager.maxSelected = 1;
    h.coordinatorAddItem = (_) => pear;
    h.interaction.activateSearch();
    tester.binding.scheduleFrame();
    await tester.pump();
    h.interaction.text.text = addPear.searchText;
    expect(h.interaction.overlay.isShowing, isTrue);
    expect(h.interaction.focus.isFocused, isTrue);
    expect(h.interaction.typingEnabled, isTrue);

    h.selection.toggle(addPear);

    expect(h.notifications, [
      [pear],
    ]);
    expect(h.announcements, [
      h.coordinatorLocalizations.formatItemSelected('Pear'),
      h.coordinatorLocalizations.formatMaxSelectionReached(1),
    ]);
    expect(h.interaction.text.text, isEmpty);
    expect(h.interaction.typingEnabled, isFalse);
    expect(h.interaction.focus.isFocused, isFalse);
    expect(h.interaction.overlay.isShowing, isFalse);
  });

  testWidgets(
    'returning an already selected value does not announce a new item',
    (tester) async {
      final h = Harness();
      addTearDown(h.dispose);
      h.selection.initialize([pear]);
      h.coordinatorAddItem = (_) =>
          const ItemDropperItem(value: 'p', label: 'Alias');
      h.interaction.text.text = addPear.searchText;

      h.selection.toggle(addPear);

      expect(h.manager.selected, [pear]);
      expect(h.announcements, isEmpty);
      expect(h.interaction.text.text, isEmpty);
    },
  );

  testWidgets('selection coordinates limits, announcements and parent sync', (
    tester,
  ) async {
    final h = Harness();
    addTearDown(h.dispose);
    h.selection.syncParent(
      items: null,
      shouldSync: false,
      maximum: 1,
      maximumChanged: true,
    );
    h.selection.toggle(apple);
    h.selection.toggle(banana);
    expect(h.manager.selected, [apple]);
    expect(h.notifications, [
      [apple],
    ]);
    expect(
      h.announcements,
      contains(ItemDropperLocalizations.english.formatItemSelected('Apple')),
    );
    h.selection.syncParent(
      items: null,
      shouldSync: false,
      maximum: 2,
      maximumChanged: true,
    );
    expect(h.manager.selected, [apple]);
    h.selection.toggle(banana);
    expect(h.manager.selected, [apple, banana]);
    final rebuildsBeforeSync = h.coordinatorRebuilds;
    h.selection.syncParent(
      items: [banana],
      shouldSync: true,
      maximum: 2,
      maximumChanged: false,
    );
    expect(h.manager.selected, [banana]);
    expect(h.coordinatorRebuilds, rebuildsBeforeSync);
    expect(h.notifications.length, 2); // Parent sync does not echo a change.
    h.selection.clearFromController();
    expect(h.manager.selected, isEmpty);
    expect(h.notifications.last, isEmpty);
    await tester.pump();
  });

  testWidgets(
    'clear button clears query before selections; disabled commands do nothing',
    (tester) async {
      final h = Harness();
      addTearDown(h.dispose);
      h.selection.initialize([apple]);
      h.interaction.text.text = 'app';
      h.selection.clearPressed();
      expect(h.manager.selected, [apple]);
      expect(h.interaction.text.text, isEmpty);
      expect(h.notifications, isEmpty);
      h.enabled = false;
      h.selection.clearFromController();
      h.selection.removeChip(apple);
      expect(h.manager.selected, [apple]);
      h.enabled = true;
      h.selection.clearPressed();
      expect(h.notifications, [<ItemDropperItem<String>>[]]);
      await tester.pump();
    },
  );
}
