import '../player/track.dart';
import '../plugin/plugin_service.dart';

/// Search across installed V2 content plugins.
///
/// In the MVP this is a thin delegating layer: it asks each
/// search-capable plugin, in order, and merges the results.
/// It does NOT contain any music source of its own, and it does
/// not fabricate results when the plugin runtime is not implemented
/// — in that case it returns an empty list and records the reason
/// in [lastError], so the UI can say so honestly.
class SearchService {
  SearchService({required PluginService pluginService})
      : _pluginService = pluginService;

  final PluginService _pluginService;
  String? lastError;

  Future<List<Track>> search(String query) async {
    lastError = null;
    if (query.trim().isEmpty) return <Track>[];
    final List<Track> results = <Track>[];
    try {
      final List<dynamic> installed = await _pluginService.listInstalled();
      for (final dynamic plugin in installed) {
        // InstalledPlugin is only known here as dynamic to keep this
        // file free of a circular import; the runtime call is what
        // matters and it throws UnimplementedError until wired.
        try {
          final Map<String, dynamic> response =
              await _pluginService.search(
            plugin.manifest.id as String,
            query,
          );
          final List<dynamic> tracks =
              response['tracks'] as List<dynamic>? ?? <dynamic>[];
          results.addAll(
            tracks.whereType<Map<String, dynamic>>().map(Track.fromJson),
          );
        } on UnimplementedError catch (e) {
          lastError = e.toString();
          // Stop at the first plugin: the runtime is the blocker,
          // not any individual plugin.
          break;
        }
      }
    } catch (e) {
      lastError = e.toString();
    }
    return results;
  }
}
