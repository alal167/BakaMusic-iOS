/// V2 plugin manifest — reused from the desktop BakaMusic V2 contract.
///
/// A plugin is a validated package (see lib/plugin/plugin_service.dart)
/// whose manifest declares what it can do. The MVP only needs the
/// fields below; extra manifest fields are preserved in [raw] and
/// passed through untouched.
enum PluginCapability {
  search,
  playlist,
  chart,
  lyrics,
  musicVideo,
  download,
  recognition,
  resolver,
}

PluginCapability? capabilityFromString(String value) {
  switch (value) {
    case 'search':
      return PluginCapability.search;
    case 'playlist':
      return PluginCapability.playlist;
    case 'chart':
      return PluginCapability.chart;
    case 'lyrics':
      return PluginCapability.lyrics;
    case 'musicVideo':
      return PluginCapability.musicVideo;
    case 'download':
      return PluginCapability.download;
    case 'recognition':
      return PluginCapability.recognition;
    case 'resolver':
      return PluginCapability.resolver;
    default:
      return null;
  }
}

class PluginManifest {
  PluginManifest({
    required this.id,
    required this.name,
    required this.version,
    this.sourceId,
    this.capabilities = const <PluginCapability>[],
    this.description,
    this.author,
    this.homepage,
    this.raw = const <String, dynamic>{},
  });

  factory PluginManifest.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawCaps =
        json['capabilities'] as List<dynamic>? ?? <dynamic>[];
    return PluginManifest(
      id: json['id'] as String? ?? json['packageId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      version: json['version'] as String? ?? '0.0.0',
      sourceId: json['sourceId'] as String?,
      capabilities: rawCaps
          .whereType<String>()
          .map(capabilityFromString)
          .whereType<PluginCapability>()
          .toList(),
      description: json['description'] as String?,
      author: json['author'] as String?,
      homepage: json['homepage'] as String?,
      raw: json,
    );
  }

  final String id;
  final String name;
  final String version;
  final String? sourceId;
  final List<PluginCapability> capabilities;
  final String? description;
  final String? author;
  final String? homepage;
  final Map<String, dynamic> raw;

  bool get canSearch => capabilities.contains(PluginCapability.search);
  bool get canResolve => capabilities.contains(PluginCapability.resolver);

  Map<String, dynamic> toJson() => raw;
}

/// A plugin subscription: a JSON document with a `plugins` list whose
/// entries are URL strings or objects with `url` / `srcUrl`.
/// Reused verbatim from the desktop subscription format.
class PluginSubscription {
  PluginSubscription({required this.pluginUrls});

  factory PluginSubscription.fromJson(Map<String, dynamic> json) {
    final List<dynamic> list = json['plugins'] as List<dynamic>? ?? <dynamic>[];
    final List<String> urls = <String>[];
    for (final dynamic entry in list) {
      if (entry is String) {
        urls.add(entry);
      } else if (entry is Map<String, dynamic>) {
        final String? url = entry['url'] as String? ?? entry['srcUrl'] as String?;
        if (url != null) urls.add(url);
      }
    }
    return PluginSubscription(pluginUrls: urls);
  }

  final List<String> pluginUrls;
}

/// One installed plugin, as recorded locally (V5 backup compatible:
/// the download URL is stored so a backup restore can re-download it).
class InstalledPlugin {
  InstalledPlugin({
    required this.manifest,
    required this.downloadUrl,
    required this.installedAt,
    this.enabled = true,
  });

  factory InstalledPlugin.fromJson(Map<String, dynamic> json) {
    return InstalledPlugin(
      manifest: PluginManifest.fromJson(
        json['manifest'] as Map<String, dynamic>? ?? <String, dynamic>{},
      ),
      downloadUrl: json['downloadUrl'] as String? ?? '',
      installedAt: DateTime.tryParse(json['installedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      enabled: json['enabled'] as bool? ?? true,
    );
  }

  final PluginManifest manifest;
  final String downloadUrl;
  final DateTime installedAt;
  bool enabled;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'manifest': manifest.toJson(),
      'downloadUrl': downloadUrl,
      'installedAt': installedAt.toIso8601String(),
      'enabled': enabled,
    };
  }
}
