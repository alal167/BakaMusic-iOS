import '../player/track.dart';

/// A playlist. [id] is a V5 entity ID, shared with the desktop app,
/// so a playlist exported in a V5 backup can be imported here unchanged.
class Playlist {
  Playlist({
    required this.id,
    required this.title,
    List<Track>? tracks,
    this.sourceId,
    this.createdAt,
  }) : tracks = tracks ?? <Track>[];

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final List<dynamic> raw = json['tracks'] as List<dynamic>? ?? <dynamic>[];
    return Playlist(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      tracks: raw
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList(),
      sourceId: json['sourceId'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'] as String),
    );
  }

  final String id;
  final String title;
  final List<Track> tracks;
  final String? sourceId;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'tracks': tracks.map((Track t) => t.toJson()).toList(),
      if (sourceId != null) 'sourceId': sourceId,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }
}

/// A favourited track, keyed by the track's V5 entity ID.
class Favorite {
  const Favorite({required this.trackId, required this.addedAt});

  factory Favorite.fromJson(Map<String, dynamic> json) {
    return Favorite(
      trackId: json['trackId'] as String? ?? '',
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final String trackId;
  final DateTime addedAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'trackId': trackId,
      'addedAt': addedAt.toIso8601String(),
    };
  }
}

/// Per-track listening statistics, keyed by V5 entity ID.
class ListeningStats {
  ListeningStats({required this.trackId, this.playCount = 0, this.totalPlayed});

  factory ListeningStats.fromJson(Map<String, dynamic> json) {
    return ListeningStats(
      trackId: json['trackId'] as String? ?? '',
      playCount: json['playCount'] as int? ?? 0,
      totalPlayed: json['totalPlayedMs'] == null
          ? null
          : Duration(milliseconds: json['totalPlayedMs'] as int),
    );
  }

  final String trackId;
  int playCount;
  Duration? totalPlayed;

  void recordPlay(Duration played) {
    playCount += 1;
    totalPlayed = (totalPlayed ?? Duration.zero) + played;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'trackId': trackId,
      'playCount': playCount,
      if (totalPlayed != null) 'totalPlayedMs': totalPlayed!.inMilliseconds,
    };
  }
}
