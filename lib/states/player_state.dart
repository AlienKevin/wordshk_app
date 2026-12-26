import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:just_audio/just_audio.dart';
import 'package:wordshk/states/speech_rate_state.dart';

import '../models/player.dart';
import '../models/speech_rate.dart';

class PlayerState with ChangeNotifier {
  PlayerState();

  @visibleForTesting
  PlayerState.withAudioPlayer(AudioPlayer player) : _audio = player;

  AudioPlayer? _audio;
  Future<void>? _configuration;
  StreamSubscription<AudioInterruptionEvent>? _interruptions;
  StreamSubscription<void>? _headphones;
  Player? currentPlayer;
  int _request = 0;
  bool _disposed = false;

  Future<void> _configure() async {
    final session = await AudioSession.instance;
    if (_disposed) return;
    const configuration = AudioSessionConfiguration.speech();
    await session.configure(configuration);
    if (_disposed) return;

    // Apply the speech attributes once, before the first load. The plugin's
    // asynchronous listener can race a rapid second tap during activation.
    final audio = AudioPlayer(
      handleInterruptions: false,
      androidApplyAudioAttributes: false,
    );
    try {
      final attributes = configuration.androidAudioAttributes;
      if (Platform.isAndroid && attributes != null) {
        await audio.setAndroidAudioAttributes(attributes);
      }
    } catch (_) {
      await audio.dispose();
      rethrow;
    }
    if (_disposed) {
      await audio.dispose();
      return;
    }
    _interruptions = session.interruptionEventStream.listen((event) {
      if (event.begin) unawaited(stop());
    });
    _headphones = session.becomingNoisyEventStream.listen((_) {
      unawaited(stop());
    });
    _audio = audio;
  }

  // Only the latest tap may start audio or change the active speaker icon.
  // just_audio's play future finishes on stop, pause or completion, so no
  // per-tap stream subscription is needed.
  Future<void> play(
    Player player,
    SpeechRateState rates, {
    VoidCallback? onUnavailable,
  }) async {
    if (_disposed) return;
    if (currentPlayer == player) return stop();
    final request = ++_request;
    currentPlayer = player;
    notifyListeners();

    try {
      if (_audio == null) {
        await (_configuration ??= _configure());
      }
      if (request != _request) return;
      final audio = _audio!;
      await audio.stop();
      if (request != _request) return;

      final rate = player.atHeader ? rates.entryHeaderRate : rates.entryEgRate;
      double speed = 1.0;
      double volume = 1.0;
      final List<AudioSource> sources;
      switch (player) {
        case OnlineTtsPlayer():
          final id = sha256.convert(
            utf8.encode(player.text.replaceAll(' ', '')),
          );
          sources = [
            AudioSource.uri(Uri.parse('http://hiujin.wordshk.cn/$id.mp3')),
          ];
          speed = switch (rate) {
            SpeechRate.verySlow => 0.6,
            SpeechRate.slow => 0.8,
            _ => 1.0,
          };
        case SyllablesPlayer():
          final clips = player.prs.where((group) => group.isNotEmpty).toList();
          if (clips.isEmpty) return;
          sources = clips
              .expandIndexed(
                (index, group) => [
                  if (index > 0) AudioSource.asset('assets/silence_800ms.mp3'),
                  for (final syllable in group)
                    AudioSource.asset('assets/jyutping_female/$syllable.mp3'),
                ],
              )
              .toList();
          speed = switch (rate) {
            SpeechRate.verySlow => 0.8,
            SpeechRate.slow => 1.2,
            _ => 1.5,
          };
          if (Platform.isIOS) volume = 0.6;
        case UrlPlayer():
          sources = [AudioSource.uri(Uri.parse(player.url))];
      }

      await audio.setAudioSources(
        sources,
        initialIndex: 0,
        initialPosition: Duration.zero,
      );
      if (request != _request) return;
      await audio.setSpeed(speed);
      if (request != _request) return;
      await audio.setVolume(volume);
      if (request != _request) return;
      await audio.play();
    } on PlayerInterruptedException {
      // Another tap, an incoming call, or page disposal cancelled this load.
    } on PlatformException catch (error) {
      // Some native interruptions arrive as 'abort' instead of a typed error.
      if (error.code != 'abort' && request == _request) onUnavailable?.call();
    } on PlayerException {
      if (request == _request) onUnavailable?.call();
    } on IOException {
      if (request == _request) onUnavailable?.call();
    } on TimeoutException {
      if (request == _request) onUnavailable?.call();
    } finally {
      if (_audio == null) _configuration = null;
      if (request == _request) {
        currentPlayer = null;
        notifyListeners();
      }
    }
  }

  Future<void> refreshPlayerState() => stop();

  Future<void> stop() async {
    if (_disposed || currentPlayer == null) return;
    ++_request;
    currentPlayer = null;
    notifyListeners();
    try {
      await _audio?.stop();
    } on PlayerInterruptedException {
      // A more recent tap already replaced the source.
    } on PlatformException catch (error) {
      if (error.code != 'abort') rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_request;
    unawaited(_interruptions?.cancel());
    unawaited(_headphones?.cancel());
    unawaited(_audio?.dispose());
    super.dispose();
  }
}
