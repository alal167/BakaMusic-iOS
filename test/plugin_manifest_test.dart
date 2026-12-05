import 'package:bakamusic_ios/plugin/plugin_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PluginManifest parses capabilities', () {
    final PluginManifest manifest = PluginManifest.fromJson(
      <String, dynamic>{
        'id': 'demo-plugin',
        'name': 'Demo',
        'version': '1.0.0',
        'capabilities': <String>['search', 'lyrics', 'resolver'],
      },
    );
    expect(manifest.canSearch, isTrue);
    expect(manifest.canResolve, isTrue);
    expect(manifest.capabilities.length, 3);
  });

  test('PluginManifest tolerates unknown capabilities', () {
    final PluginManifest manifest = PluginManifest.fromJson(
      <String, dynamic>{
        'id': 'demo-plugin',
        'name': 'Demo',
        'version': '1.0.0',
        'capabilities': <String>['search', 'not-a-real-capability'],
      },
    );
    expect(manifest.capabilities.length, 1);
  });
}
