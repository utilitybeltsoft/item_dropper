import 'package:item_dropper/item_dropper.dart';
import 'package:material_ui/material_ui.dart';

import 'demos/demo_data.dart';

/// Simulates a search service locally so the demo also works offline.
class AsyncSearchDemo extends StatefulWidget {
  const AsyncSearchDemo({super.key});

  @override
  State<AsyncSearchDemo> createState() => _AsyncSearchDemoState();
}

class _AsyncSearchDemoState extends State<AsyncSearchDemo> {
  bool _multi = false;
  bool _failNext = false;
  int _delayMs = 600;
  int _debounceMs = 250;
  int _requests = 0;
  String _lastQuery = '';
  ItemDropperItem<String>? _single;
  List<ItemDropperItem<String>> _multiple = [];

  Future<List<ItemDropperRow<String>>> _loadStates(String query) async {
    // Only requests that make it through the debounce consume a failure.
    final fail = _failNext;
    setState(() {
      _failNext = false;
      _requests++;
      _lastQuery = query;
    });
    await Future<void>.delayed(Duration(milliseconds: _delayMs));
    if (fail) throw StateError('Simulated request failure');
    final text = query.toLowerCase();
    return DemoData.states
        .where((state) => state.label.toLowerCase().contains(text))
        .toList();
  }

  Widget _preview() {
    final search = ItemDropperSearch<String>(
      load: _loadStates,
      debounce: Duration(milliseconds: _debounceMs),
    );
    const sizing = ItemDropperSizing(maxDropdownHeight: 212);
    if (_multi) {
      return MultiItemDropper<String>(
        items: const [],
        hintText: 'Search states',
        typingMode: ItemDropperTypingMode.typing,
        sizing: sizing,
        search: search,
        selectedItems: _multiple,
        isSelectionControlled: true,
        onChanged: (items) => setState(() => _multiple = List.of(items)),
      );
    }
    return SingleItemDropper<String>(
      items: const [],
      hintText: 'Search states',
      typingMode: ItemDropperTypingMode.typing,
      sizing: sizing,
      search: search,
      selectedItem: _single,
      isSelectionControlled: true,
      onChanged: (item) => setState(() => _single = item),
    );
  }

  Widget _timingSlider(
    String label,
    int milliseconds,
    double max,
    ValueChanged<int> onChanged,
  ) => Column(
    children: [
      Row(
        children: [
          Expanded(child: Text(label)),
          Text('$milliseconds ms'),
        ],
      ),
      Slider(
        value: milliseconds.toDouble(),
        max: max,
        divisions: 20,
        semanticFormatterCallback: (value) => '$label ${value.round()} ms',
        onChanged: (value) => setState(() => onChanged(value.round())),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final last = _lastQuery.isEmpty ? 'All states' : '“$_lastQuery”';
    return AlertDialog(
      title: const Text('Async search'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Search U.S. states with a simulated network delay. Type “new” '
                'quickly, then slowly, and compare the request count.',
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Multi-select'),
                value: _multi,
                onChanged: (value) => setState(() => _multi = value),
              ),
              Text(
                _requests == 0
                    ? '0 requests'
                    : '$_requests ${_requests == 1 ? 'request' : 'requests'} · $last',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: Theme.of(context).colorScheme.primary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              _preview(),
              const SizedBox(height: 20),
              _timingSlider(
                'Network delay',
                _delayMs,
                2000,
                (v) => _delayMs = v,
              ),
              _timingSlider(
                'Debounce',
                _debounceMs,
                1000,
                (v) => _debounceMs = v,
              ),
              const Text(
                'Debounce sets how long to wait for a pause in typing.',
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Fail next request'),
                subtitle: const Text('Open the dropdown, then choose Retry.'),
                value: _failNext,
                onChanged: (value) => setState(() => _failNext = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
