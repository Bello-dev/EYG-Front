import 'dart:async';

import 'package:just_audio/just_audio.dart';

enum ExamSound {
  answerSelected,
  timerTick,
  timeUp,
  examComplete,
  certificateUnlocked,
}

abstract class ExamSoundPlayer {
  Future<void> prepare();
  Future<void> play(ExamSound sound);
  Future<void> dispose();
}

class ExamSoundService implements ExamSoundPlayer {
  ExamSoundService({AudioPlayer Function()? playerFactory})
      : _playerFactory = playerFactory ?? AudioPlayer.new;

  final AudioPlayer Function() _playerFactory;
  final Map<ExamSound, AudioPlayer> _players = {};
  bool _disposed = false;

  static const _assetPaths = {
    ExamSound.answerSelected: 'assets/sounds/final_exam/answer_select.mp3',
    ExamSound.timerTick: 'assets/sounds/final_exam/timer_tick.mp3',
    ExamSound.timeUp: 'assets/sounds/final_exam/time_up.mp3',
    ExamSound.examComplete: 'assets/sounds/final_exam/exam_complete.mp3',
    ExamSound.certificateUnlocked:
        'assets/sounds/final_exam/certificate_unlock.mp3',
  };

  static const _volumes = {
    ExamSound.answerSelected: 0.85,
    ExamSound.timerTick: 0.55,
    ExamSound.timeUp: 0.9,
    ExamSound.examComplete: 1.0,
    ExamSound.certificateUnlocked: 1.0,
  };

  Future<void> preload() async {
    for (final sound in ExamSound.values) {
      await _ensurePlayer(sound);
    }
  }

  @override
  Future<void> prepare() => preload();

  @override
  Future<void> play(ExamSound sound) async {
    if (_disposed) return;

    try {
      final player = await _ensurePlayer(sound);
      await player.setVolume(_volumes[sound] ?? 1.0);

      if (sound == ExamSound.timerTick) {
        if (player.playing) {
          await player.pause();
        }
        unawaited(player.seek(Duration.zero));
        unawaited(player.play());
        return;
      }

      await player.stop();
      await player.seek(Duration.zero);
      await player.play();
    } catch (_) {
      // Ignore playback errors (missing asset, silent mode, etc.).
    }
  }

  Future<AudioPlayer> _ensurePlayer(ExamSound sound) async {
    final existing = _players[sound];
    if (existing != null) return existing;

    final player = _playerFactory();
    await player.setAsset(_assetPaths[sound]!);
    _players[sound] = player;
    return player;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    final players = _players.values.toList();
    _players.clear();
    for (final player in players) {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }
}

class FakeExamSoundService implements ExamSoundPlayer {
  final List<ExamSound> played = [];

  @override
  Future<void> prepare() async {}

  @override
  Future<void> play(ExamSound sound) async {
    played.add(sound);
  }

  @override
  Future<void> dispose() async {}
}
