import 'package:bakamusic_ios/backup/backup_v5.dart';
import 'package:bakamusic_ios/plugin/plugin_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('V5 backup round-trips playlists and plugin URLs', () {
    final V5Backup backup = V5Backup(
      version: 5,
      playlists: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'playlist-1',
          'title': 'Favourites',
          'tracks': <Map<String, dynamic>>[
            <String, dynamic>{'id': 'track-1', 'title': 'Song'},
          ],
        },
      ],
      plugins: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'plugin-1',
          'downloadUrl': 'https://example.invalid/plugin.json',
        },
      ],
    );
    final V5Backup decoded = V5Backup.decode(backup.encode());
    expect(decoded.version, 5);
    expect(decoded.isSupportedVersion, isTrue);
    expect(decoded.playlists.length, 1);
    expect(decoded.plugins.first['downloadUrl'],
        'https://example.invalid/plugin.json');
  });

  test('PluginSubscription parses URL strings and objects', () {
    final PluginSubscription sub = PluginSubscription.fromJson(
      <String, dynamic>{
        'plugins': <dynamic>[
          'https://example.invalid/a.json',
          <String, dynamic>{'url': 'https://example.invalid/b.json'},
          <String, dynamic>{'srcUrl': 'https://example.invalid/c.json'},
        ],
      },
    );
    expect(sub.pluginUrls.length, 3);
  });

  test('V1–V4 backups are accepted, V6 is not', () {
    expect(V5Backup(version: 4).isSupportedVersion, isTrue);
    expect(V5Backup(version: 6).isSupportedVersion, isFalse);
  });
}
