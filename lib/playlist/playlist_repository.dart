import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../player/track.dart';
import 'playlist.dart';

/// Persists playlists / favorites / stats locally.
///
/// Storage is deliberately boring for the MVP: one JSON document per
/// collection in SharedPreferences, using the same V5 field names as
/// the desktop app so a V5 backup import (see lib/backup/) can feed
/// the same models. No cloud sync, no WebDAV in the MVP.
class PlaylistRepository {
  PlaylistRepository({SharedPreferences? prefs}) : _prefs = prefs;

  static const String _playlistsKey = 'bakamusic.playlists.v5';
  static const String _favoritesKey = 'bakamusic.favorites.v5';
  static const String _statsKey = 'bakamusic.stats.v5';

  final SharedPreferences? _prefs;
  SharedPreferences? _resolvedPrefs;

  Future<SharedPreferences> _preferences() async {
    _resolvedPrefs ??= _prefs ?? await SharedPreferences.getInstance();
    return _resolvedPrefs!;
  }

  Future<List<Playlist>> loadPlaylists() async {
    final SharedPreferences prefs = await _preferences();
    final String? raw = prefs.getString(_playlistsKey);
    if (raw == null || raw.isEmpty) return <Playlist>[];
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(Playlist.fromJson)
        .toList();
  }

  Future<void> savePlaylists(List<Playlist> playlists) async {
    final SharedPreferences prefs = await _preferences();
    await prefs.setString(
      _playlistsKey,
      jsonEncode(playlists.map((Playlist p) => p.toJson()).toList()),
    );
  }

  Future<List<Favorite>> loadFavorites() async {
    final SharedPreferences prefs = await _preferences();
    final String? raw = prefs.getString(_favoritesKey);
    if (raw == null || raw.isEmpty) return <Favorite>[];
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(Favorite.fromJson)
        .toList();
  }

  Future<void> saveFavorites(List<Favorite> favorites) async {
    final SharedPreferences prefs = await _preferences();
    await prefs.setString(
      _favoritesKey,
      jsonEncode(favorites.map((Favorite f) => f.toJson()).toList()),
    );
  }

  Future<List<ListeningStats>> loadStats() async {
    final SharedPreferences prefs = await _preferences();
    final String? raw = prefs.getString(_statsKey);
    if (raw == null || raw.isEmpty) return <ListeningStats>[];
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(ListeningStats.fromJson)
        .toList();
  }

  Future<void> saveStats(List<ListeningStats> stats) async {
    final SharedPreferences prefs = await _preferences();
    await prefs.setString(
      _statsKey,
      jsonEncode(stats.map((ListeningStats s) => s.toJson()).toList()),
    );
  }

  /// Export everything in V5-compatible shape for backup (lib/backup/).
  Future<Map<String, dynamic>> exportV5() async {
    final List<Playlist> playlists = await loadPlaylists();
    final List<Favorite> favorites = await loadFavorites();
    final List<ListeningStats> stats = await loadStats();
    return <String, dynamic>{
      'version': 5,
      'playlists': playlists.map((Playlist p) => p.toJson()).toList(),
      'favorites': favorites.map((Favorite f) => f.toJson()).toList(),
      'stats': stats.map((ListeningStats s) => s.toJson()).toList(),
    };
  }

  Future<void> importV5(Map<String, dynamic> data) async {
    final List<dynamic> playlistsRaw =
        data['playlists'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> favoritesRaw =
        data['favorites'] as List<dynamic>? ?? <dynamic>[];
    final List<dynamic> statsRaw =
        data['stats'] as List<dynamic>? ?? <dynamic>[];
    await savePlaylists(
      playlistsRaw
          .whereType<Map<String, dynamic>>()
          .map(Playlist.fromJson)
          .toList(),
    );
    await saveFavorites(
      favoritesRaw
          .whereType<Map<String, dynamic>>()
          .map(Favorite.fromJson)
          .toList(),
    );
    await saveStats(
      statsRaw
          .whereType<Map<String, dynamic>>()
          .map(ListeningStats.fromJson)
          .toList(),
    );
  }
}

/// In-memory only variant, used by tests and by the demo seed data in
/// main.dart. Same JSON shape, no SharedPreferences involved.
class InMemoryPlaylistStore {
  final List<Playlist> playlists = <Playlist>[];
  final List<Favorite> favorites = <Favorite>[];
  final Map<String, ListeningStats> stats = <String, ListeningStats>{};

  void recordPlay(Track track, Duration played) {
    final ListeningStats entry = stats.putIfAbsent(
      track.id,
      () => ListeningStats(trackId: track.id),
    );
    entry.recordPlay(played);
  }
}
