import 'dart:async';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' hide PlayerState;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshk/models/player.dart';
import 'package:wordshk/states/player_state.dart';
import 'package:wordshk/states/speech_rate_state.dart';

class ControlledAudio extends Fake implements AudioPlayer {
  final loads = <Completer<Duration?>>[];
  final plays = <Completer<void>>[];
  final speeds = <double>[];
  final playlists = <List<AudioSource>>[];
  Object? stopFailure;
  bool disposed = false;

  @override
  Future<void> stop() async {
    final error = stopFailure;
    stopFailure = null;
    if (error != null) throw error;
  }

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> sources, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) {
    expect(initialIndex, 0);
    expect(initialPosition, Duration.zero);
    playlists.add(sources);
    final load = Completer<Duration?>();
    loads.add(load);
    return load.future;
  }

  @override
  Future<void> setSpeed(double speed) async {
    speeds.add(speed);
  }

  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> play() {
    final play = Completer<void>();
    plays.add(play);
    return play.future;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  late ControlledAudio audio;
  late PlayerState state;
  late SpeechRateState rates;
  final example = OnlineTtsPlayer(text: '你好', atHeader: false);
  final story = UrlPlayer(url: 'https://example.org/test.mp3', atHeader: false);
  final local = SyllablesPlayer(
    prs: [
      ['nei5', 'hou2'],
    ],
    atHeader: true,
  );
  Future<void> tick() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    rates = SpeechRateState(await SharedPreferences.getInstance());
    audio = ControlledAudio();
    state = PlayerState.withAudioPlayer(audio);
  });
  tearDown(() {
    if (!audio.disposed) state.dispose();
  });

  test('rapid switch ignores an earlier interrupted load', () async {
    final previous = state.play(example, rates);
    await tick();
    final current = state.play(story, rates);
    await tick();
    audio.loads.first.completeError(PlayerInterruptedException('switched'));
    await previous;
    expect(state.currentPlayer, story);
    audio.loads.last.complete(Duration.zero);
    await tick();
    expect(audio.plays, hasLength(1));
    audio.plays.single.complete();
    await current;
    expect(state.currentPlayer, isNull);
  });

  test('a late completion cannot stop the new speaker', () async {
    final first = state.play(story, rates);
    await tick();
    audio.loads.single.complete(Duration.zero);
    await tick();
    final second = state.play(local, rates);
    await tick();
    audio.plays.single.complete();
    await first;
    expect(state.currentPlayer, local);
    audio.loads.last.complete(Duration.zero);
    await tick();
    expect(audio.speeds, [1.0, 1.2]);
    audio.plays.last.complete();
    await second;
    expect(state.currentPlayer, isNull);
  });

  test('same-button stop and disposal invalidate pending plays', () async {
    final pending = state.play(local, rates);
    await tick();
    await state.play(local, rates);
    audio.loads.single.complete(Duration.zero);
    await pending;
    expect(audio.plays, isEmpty);
    expect(state.currentPlayer, isNull);
    final next = state.play(example, rates);
    await tick();
    state.dispose();
    audio.loads.last.complete(Duration.zero);
    await next;
    expect(audio.disposed, isTrue);
    expect(audio.plays, isEmpty);
  });

  test('a failed load never falls through to playback', () async {
    var warnings = 0;
    for (final source in [local, example, story]) {
      final pending = state.play(
        source,
        rates,
        onUnavailable: () => warnings++,
      );
      await tick();
      audio.loads.last.completeError(PlayerException(1, 'unavailable', 0));
      await pending;
      expect(state.currentPlayer, isNull);
    }
    expect(warnings, 3);
    expect(audio.plays, isEmpty);
  });

  test(
    'three fast taps only play the last request after a native abort',
    () async {
      var warnings = 0;
      final first = state.play(local, rates, onUnavailable: () => warnings++);
      await tick();
      audio.stopFailure = PlatformException(
        code: 'abort',
        message: 'Loading interrupted',
      );
      await state.play(local, rates);
      final last = state.play(local, rates, onUnavailable: () => warnings++);
      await tick();
      audio.loads.first.completeError(
        PlatformException(code: 'abort', message: 'Loading interrupted'),
      );
      await first;
      expect(state.currentPlayer, local);
      audio.loads.last.complete(Duration.zero);
      await tick();
      expect(audio.plays, hasLength(1));
      audio.plays.single.complete();
      await last;
      expect(warnings, 0);
      expect(state.currentPlayer, isNull);
    },
  );

  test('native playback failures still notify the listener', () async {
    var warnings = 0;
    final request = state.play(story, rates, onUnavailable: () => warnings++);
    await tick();
    audio.loads.single.completeError(PlatformException(code: 'network'));
    await request;
    expect(warnings, 1);
    expect(state.currentPlayer, isNull);
    expect(audio.plays, isEmpty);
  });

  test(
    'syllable playlists preserve order and separate pronunciations',
    () async {
      final player = SyllablesPlayer(
        prs: [
          ['nei5', 'hou2'],
          [],
          ['ho2'],
        ],
        atHeader: true,
      );
      final request = state.play(player, rates);
      await tick();
      expect(
        audio.playlists.single.map(
          (s) => (s as UriAudioSource).uri.pathSegments.last,
        ),
        ['nei5.mp3', 'hou2.mp3', 'silence_800ms.mp3', 'ho2.mp3'],
      );
      audio.loads.single.complete(Duration.zero);
      await tick();
      audio.plays.single.complete();
      await request;
    },
  );
}
