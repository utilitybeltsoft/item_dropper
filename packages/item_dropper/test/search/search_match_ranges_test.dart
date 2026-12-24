import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/src/utils/item_dropper_search_text.dart';

void main() {
  for (final sample in <(String, String, bool, List<String>)>[
    ('Café café', 'CAFE', true, ['Café', 'café']),
    ('Cafe\u0301 Cafe\u0301', 'cafe', true, ['Cafe\u0301', 'Cafe\u0301']),
    ('é', 'e', true, ['é']),
    ('e\u0301', 'e', false, ['e\u0301']),
    ('😀 Café', 'cafe', true, ['Café']),
    ('👩🏽‍💻', '💻', false, ['👩🏽‍💻']),
    ('1\uFE0F\u20E3', '1', true, ['1\uFE0F\u20E3']),
    ('가', 'ᄀ', true, ['가']),
    ('a+a+a', '+', false, ['+', '+']),
    ('banana', 'ana', false, ['ana']),
    ('aaaa', 'aa', false, ['aaaa']),
    ('İstanbul', 'i', true, ['İ']),
    ('ΟΣ ΟΣ', 'ΟΣ', false, ['ΟΣ', 'ΟΣ']),
    ('résumé', 'resume', false, []),
    ('', 'a', true, []),
    ('Café', '   ', true, []),
    ('Café', '\u0301', true, []),
  ]) {
    test(
      'maps normalized matches onto original graphemes: ${sample.$1} / ${sample.$2}',
      () {
        final ranges = ItemDropperSearchText.matchRanges(
          sample.$1,
          sample.$2,
          foldDiacritics: sample.$3,
        );
        expect(
          ranges.map((range) => sample.$1.substring(range.start, range.end)),
          sample.$4,
        );
        var previousEnd = 0;
        for (final range in ranges) {
          expect(range.start, greaterThanOrEqualTo(previousEnd));
          expect(range.end, greaterThan(range.start));
          expect(range.end, lessThanOrEqualTo(sample.$1.length));
          previousEnd = range.end;
        }
      },
    );
  }
}
