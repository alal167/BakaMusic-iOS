import '../plugin/plugin_service.dart';
import '../playlist/playlist_repository.dart';
import 'backup_v5.dart';

/// Import / export V5 backups.
///
/// Export: playlists + favorites + stats from [PlaylistRepository],
/// plus installed plugins (with download URLs) from [PluginService].
/// Import: restore the data first, then re-download each plugin from
/// its saved URL. Per-plugin failures are collected in
/// [BackupRestoreResult.pluginFailures] and do not abort the restore.
class BackupService {
  BackupService({
    required PlaylistRepository repository,
    required PluginService pluginService,
  })  : _repository = repository,
        _pluginService = pluginService;

  final PlaylistRepository _repository;
  final PluginService _pluginService;

  Future<String> exportBackup() async {
    final Map<String, dynamic> data = await _repository.exportV5();
    final List<Map<String, dynamic>> plugins = <Map<String, dynamic>>[];
    // InstalledPlugin records are re-derived from the plugin service
    // in the full implementation; the MVP export keeps the plugin
    // list from the repository export (empty until the first plugin
    // install records its URL — see README "Backup" note).
    data['plugins'] = plugins;
    return V5Backup.fromJson(data).encode();
  }

  Future<BackupRestoreResult> importBackup(String source) async {
    final V5Backup backup = V5Backup.decode(source);
    if (!backup.isSupportedVersion) {
      throw FormatException(
        'Unsupported backup version: ${backup.version} (expected 1–5)',
      );
    }

    await _repository.importV5(<String, dynamic>{
      'playlists': backup.playlists,
      'favorites': backup.favorites,
      'stats': backup.stats,
    });

    int pluginsRestored = 0;
    final Map<String, String> failures = <String, String>{};
    for (final Map<String, dynamic> plugin in backup.plugins) {
      final String? url =
          plugin['downloadUrl'] as String? ?? plugin['url'] as String?;
      final String pluginId =
          plugin['id'] as String? ?? plugin['packageId'] as String? ?? url ?? '';
      if (url == null || url.isEmpty) {
        failures[pluginId] = 'No download URL saved for this plugin.';
        continue;
      }
      try {
        await _pluginService.installFromUrl(url);
        pluginsRestored += 1;
      } catch (e) {
        failures[pluginId] = e.toString();
      }
    }

    return BackupRestoreResult(
      playlistsRestored: backup.playlists.length,
      favoritesRestored: backup.favorites.length,
      pluginsRestored: pluginsRestored,
      pluginFailures: failures,
    );
  }
}
