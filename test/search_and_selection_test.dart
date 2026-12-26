import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordshk/src/rust/api/api.dart' show Script;
import 'package:wordshk/states/entry_state.dart';
import 'package:wordshk/states/latest_search.dart';

void main() {
  Future<void> tick() => Future<void>.delayed(Duration.zero);

  test('only the final queued search runs and displays its results', () async {
    final queue = LatestSearch<int>();
    final calls = <Completer<int>>[];
    final results = <int>[];
    void search() => queue.run(
      () {
        calls.add(Completer<int>());
        return calls.last.future;
      },
      results.add,
      (e, _) => fail(e.toString()),
    );

    search();
    search();
    search();
    expect(calls, hasLength(1));
    calls.first.complete(22);
    await tick();
    expect(calls, hasLength(2));
    expect(results, isEmpty);
    calls.last.complete(44);
    await tick();
    expect(results, [44]);
  });

  test(
    'clear invalidates pending results and subsequent searches still run',
    () async {
      final queue = LatestSearch<int>();
      final inFlight = Completer<int>();
      final results = <int>[];
      final errors = <Object>[];
      void report(Object e, StackTrace stack) => errors.add(e);
      queue.run(() => inFlight.future, results.add, report);
      queue.run(() async => 1, results.add, report);
      queue.cancel();
      inFlight.complete(2);
      await tick();
      expect(results, isEmpty);
      queue.run(() async => throw StateError('invalid'), results.add, report);
      await tick();
      expect(errors.single, isA<StateError>());
      queue.run(() async => 3, results.add, report);
      await tick();
      expect(results, [3]);
    },
  );

  test('selection changes ignore old lookups and cache by script', () async {
    final responses = <Completer<int?>>[];
    final state = EntryState(
      lookup: ({required query, required script}) {
        responses.add(Completer<int?>());
        return responses.last.future;
      },
    );
    final old = state.setSelectedContent('天', Script.traditional);
    final current = state.setSelectedContent('天空', Script.traditional);
    responses[1].complete(24);
    await current;
    responses[0].complete(18);
    await old;
    expect(state.entryId, 24);
    await state.setSelectedContent(null, Script.traditional);
    expect(state.entryId, isNull);
    await state.setSelectedContent('天空', Script.traditional);
    expect(state.entryId, 24);
    final pending = state.setSelectedContent('天空', Script.simplified);
    expect(state.entryId, isNull);
    expect(responses, hasLength(3));
    state.dispose();
    responses.last.complete(36);
    await pending;
    expect(state.entryId, isNull);
  });
}
