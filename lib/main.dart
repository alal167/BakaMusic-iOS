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
          title: '演示歌单',
          tracks: const <Track>[
            Track(
              id: 'demo-track-1',
              title: '演示歌曲——请通过插件添加真实歌曲',
              artist: '未内置音源',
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
          (results.isEmpty ? '没有结果（或没有插件运行）。' : null);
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
            label: '音乐库',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: '搜索'),
          BottomNavigationBarItem(
            icon: Icon(Icons.extension),
            label: '插件',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: '设置',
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
      return const Center(child: Text('还没有歌单。'));
    }
    return ListView(
      children: store.playlists
          .expand(
            (Playlist playlist) => <Widget>[
              ListTile(
                title: Text(playlist.title),
                subtitle: Text('${playlist.tracks.length} 首歌曲'),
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
              labelText: '通过已安装的 V2 插件搜索',
              border: OutlineInputBorder(),
            ),
            onChanged: onQueryChanged,
            onSubmitted: (_) => onSearch(),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: searching ? null : onSearch,
            child: Text(searching ? '搜索中…' : '搜索'),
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
            '通过链接安装 V2 内容插件。本应用未内置任何插件或音源。',
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              labelText: '插件 manifest 链接',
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
                  _status = '已安装：${installed.manifest.name}';
                });
              } catch (e) {
                setState(() => _status = '安装失败：$e');
              }
            },
            child: const Text('安装插件'),
          ),
          if (_status != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(_status!),
          ],
          const SizedBox(height: 12),
          const Text(
            '注意：安装 manifest 还不会执行插件代码。Dart QuickJS / Rust FFI '
            '运行环境还是占位，见 README.md。',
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
          Text('仅自签 / 侧载，不走 TestFlight 和 App Store。'),
          SizedBox(height: 8),
          Text(
            '最小版暂不包含：MV、杜比 / Atmos、识曲、WebDAV、锁屏 / '
            '画中画。',
          ),
        ],
      ),
    );
  }
}
