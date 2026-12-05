import 'dart:async';

import 'package:just_audio/just_audio.dart' as just_audio;
// media_kit also exports a `Track` (audio/video/subtitle track);
// hide it so our own Track model (track.dart) is unambiguous.
import 'package:media_kit/media_kit.dart' hide Track;

import 'track.dart';

/// Playback state exposed to the UI. Kept deliberately small for the MVP:
/// no MV, no Dolby/Atmos, no song recognition.
enum PlayerState { idle, loading, playing, paused, completed, error }

/// One playback engine. The MVP ships two:
/// 1. [MediaKitPlayerEngine] — primary, libmpv/FFmpeg via media_kit,
///    closest to the desktop libmpv + LibreMPEG core.
/// 2. [JustAudioPlayerEngine] — fallback, AVPlayer on iOS via just_audio.
abstract class PlayerEngine {
  Future<void> playTrack(Track track);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> stop();
  Future<void> dispose();
  Stream<Duration> get positionStream;
  Stream<PlayerState> get stateStream;
}

class MediaKitPlayerEngine implements PlayerEngine {
  MediaKitPlayerEngine() : _player = Player();

  final Player _player;
  final StreamController<PlayerState> _stateController =
      StreamController<PlayerState>.broadcast();

  @override
  Stream<Duration> get positionStream => _player.stream.position;

  @override
  Stream<PlayerState> get stateStream => _stateController.stream;

  @override
  Future<void> playTrack(Track track) async {
    _stateController.add(PlayerState.loading);
    final String? url = track.audioUrl;
    if (track.isLocal && track.localPath != null) {
      await _player.open(Media('file://${track.localPath}'));
    } else if (url != null && url.isNotEmpty) {
      await _player.open(Media(url));
    } else {
      _stateController.add(PlayerState.error);
      throw StateError('Track has no playable URL or local path: ${track.id}');
    }
    await _player.play();
    _stateController.add(PlayerState.playing);
  }

  @override
  Future<void> play() async {
    await _player.play();
    _stateController.add(PlayerState.playing);
  }

  @override
  Future<void> pause() async {
    await _player.pause();
    _stateController.add(PlayerState.paused);
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    await _player.stop();
    _stateController.add(PlayerState.idle);
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _player.dispose();
  }
}

class JustAudioPlayerEngine implements PlayerEngine {
  JustAudioPlayerEngine() : _player = just_audio.AudioPlayer();

  final just_audio.AudioPlayer _player;
  final StreamController<PlayerState> _stateController =
      StreamController<PlayerState>.broadcast();

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<PlayerState> get stateStream => _stateController.stream;

  @override
  Future<void> playTrack(Track track) async {
    _stateController.add(PlayerState.loading);
    final String? url = track.audioUrl;
    if (track.isLocal && track.localPath != null) {
      await _player.setFilePath(track.localPath!);
    } else if (url != null && url.isNotEmpty) {
      await _player.setUrl(url);
    } else {
      _stateController.add(PlayerState.error);
      throw StateError('Track has no playable URL or local path: ${track.id}');
    }
    await _player.play();
    _stateController.add(PlayerState.playing);
  }

  @override
  Future<void> play() async {
    await _player.play();
    _stateController.add(PlayerState.playing);
  }

  @override
  Future<void> pause() async {
    await _player.pause();
    _stateController.add(PlayerState.paused);
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    await _player.stop();
    _stateController.add(PlayerState.idle);
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _player.dispose();
  }
}

/// Owns the queue and the current engine. The UI talks to this class only.
///
/// Background audio / Now Playing (lock screen, Control Center) is a
/// STUB in the MVP: `Info.plist` already declares the `audio`
/// background mode, but no MPNowPlayingInfoCenter / audio_service
/// wiring is done yet. See README.md "Stubbed vs working" and the
/// TODO in [NowPlayingService].
class PlayerService {
  /// The playback engine is created lazily on first use, so constructing
  /// a [PlayerService] never touches media_kit. That matters because
  /// media_kit requires `MediaKit.ensureInitialized()` (called in
  /// `main()`) before any `Player` is created — without this, building
  /// the home screen (e.g. in a widget test, which bypasses `main()`)
  /// would throw at startup.
  PlayerService({PlayerEngine? engine}) : _engineOverride = engine;

  final PlayerEngine? _engineOverride;
  PlayerEngine? _engine;

  PlayerEngine get _playerEngine =>
      _engine ??= _engineOverride ?? MediaKitPlayerEngine();

  final List<Track> _queue = <Track>[];
  int _currentIndex = -1;

  List<Track> get queue => List<Track>.unmodifiable(_queue);
  Track? get currentTrack =>
      _currentIndex >= 0 && _currentIndex < _queue.length
          ? _queue[_currentIndex]
          : null;
  Stream<PlayerState> get stateStream => _playerEngine.stateStream;
  Stream<Duration> get positionStream => _playerEngine.positionStream;

  /// Switch to the fallback engine (e.g. if media_kit fails on a
  /// particular file / stream). The queue and position are not carried
  /// over automatically in the MVP — the caller re-plays the track.
  Future<void> useFallbackEngine() async {
    if (_engine != null) {
      await _engine!.dispose();
    }
    _engine = JustAudioPlayerEngine();
  }

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async {
    _queue
      ..clear()
      ..addAll(tracks);
    _currentIndex = startIndex;
    final Track? track = currentTrack;
    if (track != null) {
      await _playerEngine.playTrack(track);
    }
  }

  Future<void> play() => _playerEngine.play();
  Future<void> pause() => _playerEngine.pause();
  Future<void> seek(Duration position) => _playerEngine.seek(position);

  Future<void> next() async {
    if (_currentIndex + 1 < _queue.length) {
      _currentIndex++;
      await _playerEngine.playTrack(_queue[_currentIndex]);
    }
  }

  Future<void> previous() async {
    if (_currentIndex > 0) {
      _currentIndex--;
      await _playerEngine.playTrack(_queue[_currentIndex]);
    }
  }

  Future<void> dispose() async {
    if (_engine != null) {
      await _engine!.dispose();
    }
  }
}

/// STUB — do not treat as working lock-screen / Now Playing support.
///
/// Intended implementation: update MPNowPlayingInfoCenter via a
/// platform channel (or the `audio_service` package) from
/// [PlayerService.currentTrack] + position. Until that is wired,
/// background audio keeps playing (Info.plist `audio` mode) but the
/// lock screen shows no track metadata.
class NowPlayingService {
  // TODO: wire MPNowPlayingInfoCenter / audio_service here.
  void updateNowPlaying(Track track, Duration position) {
    // Intentionally a no-op in the MVP skeleton.
  }
}
