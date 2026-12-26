import 'package:flutter_test/flutter_test.dart';
import 'package:wordshk/dictionary_links.dart';

void main() {
  test('dictionary links prefer a valid w fragment', () {
    expect(
      fragmentEntryId(Uri.parse('https://words.hk/zidin/v/92598#w100955')),
      100955,
    );
    expect(
      fragmentEntryId(Uri.parse('https://words.hk/zidin/幾#w96806')),
      96806,
    );
    expect(dictionaryId('92598'), 92598);
  });

  test('invalid or oversized anchors cannot reach unsigned Rust IDs', () {
    for (final value in ['', '0', '-1', '2.5', '12/3', 'abc', '4294967296']) {
      expect(dictionaryId(value), isNull);
      expect(
        fragmentEntryId(Uri.parse('https://words.hk/zidin/幾#w$value')),
        isNull,
      );
    }
    expect(fragmentEntryId(Uri.parse('https://words.hk/zidin/幾#1')), isNull);
    expect(dictionaryId(null), isNull);
  });
}
