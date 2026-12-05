import 'dart:convert';

/// V5 backup format — reused from the desktop BakaMusic app.
///
/// A V5 backup is a JSON document with:
/// - `version`: 5 (readers also accept legacy V1–V4, see below)
/// - `playlists`, `favorites`, `stats`: V5 entity records, keyed by
///   the same canonical entity IDs used on desktop
/// - `plugins`: installed plugins, each with its download URL
///
/// Restore rule (desktop behaviour, kept here): playlists / favorites /
/// stats are restored first; plugins are then re-downloaded from
/// their saved URLs. A plugin download failure is reported per
/// plugin and does NOT block the playlist restore.
class V5Backup {
  V5Backup({
    required this.version,
    this.playlists = const <Map<String, dynamic>>[],
    this.favorites = const <Map<String, dynamic>>[],
    this.stats = const <Map<String, dynamic>>[],
    this.plugins = const <Map<String, dynamic>>[],
  });

  factory V5Backup.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> asList(dynamic value) {
      if (value is! List<dynamic>) return <Map<String, dynamic>>[];
      return value.whereType<Map<String, dynamic>>().toList();
    }

    return V5Backup(
      version: json['version'] as int? ?? 0,
      playlists: asList(json['playlists']),
      favorites: asList(json['favorites']),
      stats: asList(json['stats']),
      plugins: asList(json['plugins']),
    );
  }

  final int version;
  final List<Map<String, dynamic>> playlists;
  final List<Map<String, dynamic>> favorites;
  final List<Map<String, dynamic>> stats;
  final List<Map<String, dynamic>> plugins;

  /// V5 is current. V1–V4 are accepted by the desktop reader and
  /// are accepted here too, but only V5 is written out.
  bool get isSupportedVersion => version >= 1 && version <= 5;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'version': 5,
      'playlists': playlists,
      'favorites': favorites,
      'stats': stats,
      'plugins': plugins,
    };
  }

  String encode() => jsonEncode(toJson());

  static V5Backup decode(String source) {
    return V5Backup.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }
}

/// Result of one backup restore, per-plugin outcomes included.
class BackupRestoreResult {
  BackupRestoreResult({
    required this.playlistsRestored,
    required this.favoritesRestored,
    required this.pluginsRestored,
    required this.pluginFailures,
  });

  final int playlistsRestored;
  final int favoritesRestored;
  final int pluginsRestored;

  /// pluginId -> error message, for plugins that failed to re-download.
  /// These do not block the rest of the restore.
  final Map<String, String> pluginFailures;

  bool get hasFailures => pluginFailures.isNotEmpty;
}
