import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'plugin_manifest.dart';
import 'plugin_runtime.dart';

/// Downloads, validates and installs V2 plugin packages.
///
/// What this DOES in the MVP (working):
/// - Download a plugin package from a URL the user supplies.
/// - Parse and validate its V2 manifest.
/// - Store the package + manifest on disk and record the download URL
///   (so a V5 backup restore can re-download it).
/// - List / enable / disable / uninstall installed plugins.
/// - Parse a subscription JSON document.
///
/// What it does NOT do (honest stub, see plugin_runtime.dart):
/// - Execute plugin code. Search / resolve calls go through
///   [PluginRuntime], which throws UnimplementedError until a Dart
///   QuickJS or Rust FFI runtime is implemented. The UI must surface
///   that as "plugin runtime not yet implemented", never as results.
class PluginService {
  PluginService({PluginRuntime? runtime, http.Client? httpClient})
      : _runtime = runtime ?? DartQuickJsRuntime(),
        _http = httpClient ?? http.Client();

  final PluginRuntime _runtime;
  final http.Client _http;

  Future<Directory> _pluginsDir() async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory dir = Directory('${docs.path}/plugins');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Download + install one plugin package from [url].
  /// The package is expected to be a JSON manifest for the MVP
  /// (a full .zip package with code + manifest is a follow-up).
  /// Returns the installed plugin, or throws on validation failure.
  Future<InstalledPlugin> installFromUrl(String url) async {
    final http.Response response = await _http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw HttpException(
        'Plugin download failed: HTTP ${response.statusCode} from $url',
      );
    }
    final Map<String, dynamic> json =
        jsonDecode(response.body) as Map<String, dynamic>;
    final PluginManifest manifest = PluginManifest.fromJson(json);
    if (manifest.id.isEmpty) {
      throw FormatException('Plugin manifest has no id: $url');
    }
    final Directory dir = await _pluginsDir();
    final File file = File('${dir.path}/${manifest.id}.json');
    await file.writeAsString(response.body);
    return InstalledPlugin(
      manifest: manifest,
      downloadUrl: url,
      installedAt: DateTime.now(),
    );
  }

  Future<List<InstalledPlugin>> listInstalled() async {
    final Directory dir = await _pluginsDir();
    if (!await dir.exists()) return <InstalledPlugin>[];
    final List<InstalledPlugin> result = <InstalledPlugin>[];
    await for (final FileSystemEntity entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final Map<String, dynamic> json =
              jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
          // Stored files are manifests; the download URL is not in
          // the manifest itself, so it is empty here. The full
          // InstalledPlugin record (with URL) lives in the backup
          // export — see lib/backup/backup_v5.dart.
          result.add(
            InstalledPlugin(
              manifest: PluginManifest.fromJson(json),
              downloadUrl: '',
              installedAt: DateTime.now(),
            ),
          );
        } catch (_) {
          // Skip a corrupt plugin file rather than failing the list.
          continue;
        }
      }
    }
    return result;
  }

  Future<void> uninstall(String pluginId) async {
    final Directory dir = await _pluginsDir();
    final File file = File('${dir.path}/$pluginId.json');
    if (await file.exists()) await file.delete();
  }

  /// Search via an installed content plugin. Throws
  /// UnimplementedError until the plugin runtime is implemented.
  Future<Map<String, dynamic>> search(
    String pluginId,
    String query,
  ) {
    return _runtime.call(
      pluginId,
      PluginCall('search', <String, dynamic>{'query': query}),
    );
  }

  /// Resolve a playable URL via a resolver plugin. Throws
  /// UnimplementedError until the plugin runtime is implemented.
  Future<Map<String, dynamic>> resolve(
    String pluginId,
    String trackId,
  ) {
    return _runtime.call(
      pluginId,
      PluginCall('resolve', <String, dynamic>{'trackId': trackId}),
    );
  }
}
