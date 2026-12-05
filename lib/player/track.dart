/// A single playable track.
///
/// The [id] is the desktop V5 entity ID, so playlists / favorites /
/// listening stats created here can round-trip through a V5 backup
/// shared with the desktop BakaMusic app. Do not generate a second,
/// iOS-only ID scheme — reuse the V5 ID as the canonical identity.
class Track {
  const Track({
    required this.id,
    required this.title,
    this.artist,
    this.album,
    this.duration,
    this.sourceId,
    this.providerId,
    this.audioUrl,
    this.coverUrl,
    this.isLocal = false,
    this.localPath,
  });

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String?,
      album: json['album'] as String?,
      duration: json['durationMs'] == null
          ? null
          : Duration(milliseconds: json['durationMs'] as int),
      sourceId: json['sourceId'] as String?,
      providerId: json['providerId'] as String?,
      audioUrl: json['audioUrl'] as String?,
      coverUrl: json['coverUrl'] as String?,
      isLocal: json['isLocal'] as bool? ?? false,
      localPath: json['localPath'] as String?,
    );
  }

  final String id;
  final String title;
  final String? artist;
  final String? album;
  final Duration? duration;

  /// V2 plugin package ID that supplied this track (e.g. its `sourceId`).
  final String? sourceId;

  /// The V2 content plugin that resolved the playable URL, if any.
  final String? providerId;

  /// Resolved playable URL (HTTP/HLS). Null for local files until
  /// [localPath] is used instead. Never a bundled music source —
  /// BakaMusic ships no online source.
  final String? audioUrl;
  final String? coverUrl;
  final bool isLocal;
  final String? localPath;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      if (artist != null) 'artist': artist,
      if (album != null) 'album': album,
      if (duration != null) 'durationMs': duration!.inMilliseconds,
      if (sourceId != null) 'sourceId': sourceId,
      if (providerId != null) 'providerId': providerId,
      if (audioUrl != null) 'audioUrl': audioUrl,
      if (coverUrl != null) 'coverUrl': coverUrl,
      'isLocal': isLocal,
      if (localPath != null) 'localPath': localPath,
    };
  }

  String get displayArtist => artist ?? 'Unknown artist';
}
