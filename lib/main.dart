import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart' hide Playlist, Track;

import 'player/player_service.dart';
import 'player/track.dart';
import 'playlist/playlist.dart';
import 'playlist/playlist_repository.dart';
import 'plugin/plugin_service.dart';
import 'services/search_service.dart';

void main() {
  // media_kit requires this before any Player is created, otherwise
  // Player() throws at runtime (including on iOS).
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const BakaMusicApp());
}

/// BakaMusic iOS — Flutter MVP.
///
/// Self-sign / sideload only. No TestFlight, no App Store submission.
/// No online music source is bundled; content arrives only through
/// user-installed V2 plugins (see lib/plugin/).
class BakaMusicApp extends StatelessWidget {
  const BakaMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BakaMusic',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final PlayerService _player;
  late final PluginService _plugins;
  late final SearchService _search;
  late final InMemoryPlaylistStore _store;
  int _tabIndex = 0;
  String _searchQuery = '';
  List<Track> _searchResults = <Track>[];
  String? _searchNote;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _player = PlayerService();
    _plugins = PluginService();
    _search = SearchService(pluginService: _plugins);
    _store = InMemoryPlaylistStore()
      ..playlists.add(
        Playlist(
          id: 'demo-playlist-1',
          title: 'Demo playlist',
          tracks: const <Track>[
            Track(
              id: 'demo-track-1',
              title: 'Demo track — add a real track via a plugin',
              artist: 'No source bundled',
            ),
          ],
        ),
      );
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    setState(() {
      _searching = true;
      _searchNote = null;
    });
    final List<Track> results = await _search.search(_searchQuery);
    setState(() {
      _searching = false;
      _searchResults = results;
      _searchNote = _search.lastError ??
          (results.isEmpty ? 'No results (or no plugin ran).' : null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = <Widget>[
      _LibraryTab(
        store: _store,
        onPlay: (Track track) async {
          await _player.playQueue(<Track>[track]);
          if (mounted) setState(() {});
        },
      ),
      _SearchTab(
        query: _searchQuery,
        onQueryChanged: (String value) => _searchQuery = value,
        onSearch: _runSearch,
        searching: _searching,
        results: _searchResults,
        note: _searchNote,
        onPlay: (Track track) async {
          await _player.playQueue(<Track>[track]);
          if (mounted) setState(() {});
        },
      ),
      _PluginsTab(pluginService: _plugins),
      const _SettingsTab(),
    ];
    final Track? current = _player.currentTrack;
    return Scaffold(
      appBar: AppBar(title: const Text('BakaMusic')),
      body: Column(
        children: <Widget>[
          Expanded(child: tabs[_tabIndex]),
          if (current != null)
            ListTile(
              leading: const Icon(Icons.music_note),
              title: Text(current.title),
              subtitle: Text(current.displayArtist),
              trailing: IconButton(
                icon: const Icon(Icons.pause),
                onPressed: () async {
                  await _player.pause();
                  if (mounted) setState(() {});
                },
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (int index) => setState(() => _tabIndex = index),
        type: BottomNavigationBarType.fixed,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music),
            label: 'Library',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(
            icon: Icon(Icons.extension),
            label: 'Plugins',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _LibraryTab extends StatelessWidget {
  const _LibraryTab({required this.store, required this.onPlay});

  final InMemoryPlaylistStore store;
  final Future<void> Function(Track track) onPlay;

  @override
  Widget build(BuildContext context) {
    if (store.playlists.isEmpty) {
      return const Center(child: Text('No playlists yet.'));
    }
    return ListView(
      children: store.playlists
          .expand(
            (Playlist playlist) => <Widget>[
              ListTile(
                title: Text(playlist.title),
                subtitle: Text('${playlist.tracks.length} tracks'),
              ),
              ...playlist.tracks.map(
                (Track track) => ListTile(
                  leading: const Icon(Icons.music_note),
                  title: Text(track.title),
                  subtitle: Text(track.displayArtist),
                  onTap: () => onPlay(track),
                ),
              ),
            ],
          )
          .toList(),
    );
  }
}

class _SearchTab extends StatelessWidget {
  const _SearchTab({
    required this.query,
    required this.onQueryChanged,
    required this.onSearch,
    required this.searching,
    required this.results,
    required this.note,
    required this.onPlay,
  });

  final String query;
  final ValueChanged<String> onQueryChanged;
  final Future<void> Function() onSearch;
  final bool searching;
  final List<Track> results;
  final String? note;
  final Future<void> Function(Track track) onPlay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: <Widget>[
          TextField(
            controller: TextEditingController(text: query),
            decoration: const InputDecoration(
              labelText: 'Search (via installed V2 plugins)',
              border: OutlineInputBorder(),
            ),
            onChanged: onQueryChanged,
            onSubmitted: (_) => onSearch(),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: searching ? null : onSearch,
            child: Text(searching ? 'Searching…' : 'Search'),
          ),
          if (note != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(note!, style: const TextStyle(color: Colors.grey)),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              children: results
                  .map(
                    (Track track) => ListTile(
                      leading: const Icon(Icons.music_note),
                      title: Text(track.title),
                      subtitle: Text(track.displayArtist),
                      onTap: () => onPlay(track),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PluginsTab extends StatefulWidget {
  const _PluginsTab({required this.pluginService});

  final PluginService pluginService;

  @override
  State<_PluginsTab> createState() => _PluginsTabState();
}

class _PluginsTabState extends State<_PluginsTab> {
  String _url = '';
  String? _status;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Install a V2 content plugin by URL. No plugin or music '
            'source is bundled with this app.',
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Plugin manifest URL',
              border: OutlineInputBorder(),
            ),
            onChanged: (String value) => _url = value,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              try {
                final dynamic installed =
                    await widget.pluginService.installFromUrl(_url);
                setState(() {
                  _status = 'Installed: ${installed.manifest.name}';
                });
              } catch (e) {
                setState(() => _status = 'Install failed: $e');
              }
            },
            child: const Text('Install plugin'),
          ),
          if (_status != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(_status!),
          ],
          const SizedBox(height: 12),
          const Text(
            'Note: installing a manifest does not execute plugin code '
            'yet. The Dart QuickJS / Rust FFI runtime is a stub — see '
            'README.md.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('BakaMusic iOS MVP 0.1.0'),
          SizedBox(height: 8),
          Text('Self-sign / sideload only — no TestFlight, no App Store.'),
          SizedBox(height: 8),
          Text(
            'Out of scope for the MVP: MV, Dolby/Atmos, song '
            'recognition, WebDAV, lock-screen / Picture-in-Picture.',
          ),
        ],
      ),
    );
  }
}
