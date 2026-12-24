import 'package:material_ui/material_ui.dart';
import 'package:item_dropper/item_dropper.dart';

/// Interactive search previews using the same policy for both dropdowns.
class SearchFeaturesDemo extends StatefulWidget {
  const SearchFeaturesDemo({super.key});

  @override
  State<SearchFeaturesDemo> createState() => _SearchFeaturesDemoState();
}

class _SearchFeaturesDemoState extends State<SearchFeaturesDemo> {
  static const _items = [
    ItemDropperItem(value: 'cafe', label: 'Café'),
    ItemDropperItem(value: 'decomposed', label: 'Cafe\u0301'),
    ItemDropperItem(value: 'resume', label: 'Résumé'),
    ItemDropperItem(value: 'sao', label: 'São Paulo'),
    ItemDropperItem(value: 'naive', label: 'Naïve café'),
    ItemDropperItem(value: 'angstrom', label: 'Ångström'),
    ItemDropperItem(value: 'emoji', label: '👩🏽‍💻 Café'),
    ItemDropperItem(value: 'repeated', label: 'Café café'),
  ];

  ItemDropperSearch<String> _search = const ItemDropperSearch();
  ItemDropperItem<String>? _single;
  List<ItemDropperItem<String>> _multiple = [];

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Search features'),
    content: SizedBox(
      width: 540,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Try cafe, resume, sao or angstrom. The list includes both '
              'composed and decomposed accents, plus emoji. Original labels stay unchanged.',
            ),
            SwitchListTile(
              key: const ValueKey('searchFoldDiacritics'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Fold diacritics'),
              subtitle: const Text('Match cafe with Café; on by default.'),
              value: _search.foldDiacritics,
              onChanged: (value) => setState(() {
                _search = ItemDropperSearch(
                  foldDiacritics: value,
                  highlightMatches: _search.highlightMatches,
                );
              }),
            ),
            SwitchListTile(
              key: const ValueKey('searchHighlightMatches'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Highlight matches'),
              subtitle: const Text(
                'Emphasize matching label text; on by default.',
              ),
              value: _search.highlightMatches,
              onChanged: (value) => setState(() {
                _search = ItemDropperSearch(
                  foldDiacritics: _search.foldDiacritics,
                  highlightMatches: value,
                );
              }),
            ),
            const SizedBox(height: 12),
            const Text('Single-select'),
            SingleItemDropper<String>(
              key: const ValueKey('searchSinglePreview'),
              items: _items,
              selectedItem: _single,
              isSelectionControlled: true,
              typingMode: ItemDropperTypingMode.typing,
              search: _search,
              onChanged: (item) => setState(() => _single = item),
            ),
            const SizedBox(height: 20),
            const Text('Multi-select'),
            MultiItemDropper<String>(
              key: const ValueKey('searchMultiPreview'),
              items: _items,
              selectedItems: _multiple,
              isSelectionControlled: true,
              typingMode: ItemDropperTypingMode.typing,
              search: _search,
              onChanged: (items) => setState(() => _multiple = List.of(items)),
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
