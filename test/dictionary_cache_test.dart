import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordshk/dictionary_cache.dart';

void main() {
  late Directory temp;
  late File live;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('words-hk-test-');
    live = File('${temp.path}/dict.db');
    await live.writeAsString('old');
  });
  tearDown(() => temp.delete(recursive: true));

  test('a matching dictionary skips asset loading and writing', () async {
    await prepareDictionary(
      live,
      isCurrent: (_) async => true,
      load: () => throw StateError('unexpected decompression'),
    );
    expect(await live.readAsString(), 'old');
  });

  test(
    'replaces a stale dictionary only after validating streamed bytes',
    () async {
      final data = gzip.encode('new'.codeUnits);
      await prepareDictionary(
        live,
        isCurrent: (candidate) async {
          expect(await live.readAsString(), 'old');
          return await candidate.readAsString() == 'new';
        },
        load: () => Stream.fromIterable([data.sublist(0, 4), data.sublist(4)]),
      );
      expect(await live.readAsString(), 'new');
      expect(temp.listSync(), hasLength(1));
    },
  );

  test(
    'corrupt archive or invalid metadata keeps the previous database',
    () async {
      for (final bytes in [
        [0, 1, 2, 3],
        gzip.encode('bad'.codeUnits),
      ]) {
        await expectLater(
          prepareDictionary(
            live,
            isCurrent: (_) async => false,
            load: () => Stream.value(bytes),
          ),
          throwsA(isA<Exception>()),
        );
        expect(await live.readAsString(), 'old');
        expect(temp.listSync(), hasLength(1));
      }
    },
  );
}
