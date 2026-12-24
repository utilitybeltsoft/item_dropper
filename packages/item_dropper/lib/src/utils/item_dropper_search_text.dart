import 'package:unorm_dart/unorm_dart.dart' as unicode;
import 'package:characters/characters.dart';

/// Shared text normalization for built-in search and its visual matches.
class ItemDropperSearchText {
  const ItemDropperSearchText._();

  static final _marks = RegExp(r'\p{M}', unicode: true);

  static String normalize(String text, {bool foldDiacritics = false}) {
    final lower = text.toLowerCase();
    return foldDiacritics ? unicode.nfd(lower).replaceAll(_marks, '') : lower;
  }

  /// Literal, non-overlapping matches mapped back to original UTF-16 ranges.
  /// Expand matches to whole graphemes, including accents, surrogate pairs and
  /// ZWJ emoji. Merge spans that touch the same original grapheme.
  static List<({int start, int end})> matchRanges(
    String label,
    String query, {
    bool foldDiacritics = false,
  }) {
    final needle = normalize(query.trim(), foldDiacritics: foldDiacritics);
    if (needle.isEmpty || label.isEmpty) return const [];
    final haystack = normalize(label, foldDiacritics: foldDiacritics);
    var match = haystack.indexOf(needle);
    if (match < 0) return const [];

    final starts = <int>[];
    final ends = <int>[];
    var offset = 0;
    for (final grapheme in label.characters) {
      final length = normalize(grapheme, foldDiacritics: foldDiacritics).length;
      starts.addAll(List.filled(length, offset));
      offset += grapheme.length;
      ends.addAll(List.filled(length, offset));
    }
    assert(starts.length == haystack.length);
    final ranges = <({int start, int end})>[];
    while (match >= 0) {
      final range = (
        start: starts[match],
        end: ends[match + needle.length - 1],
      );
      if (ranges.isNotEmpty && range.start <= ranges.last.end) {
        final previous = ranges.removeLast();
        ranges.add((start: previous.start, end: range.end));
      } else {
        ranges.add(range);
      }
      match = haystack.indexOf(needle, match + needle.length);
    }
    return ranges;
  }
}
