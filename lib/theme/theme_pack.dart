import 'dart:convert';

/// `bakamusic-theme@2` theme-pack contract, reused from desktop.
///
/// A theme pack is `config.json` + `index.css` (+ optional
/// `imgs/` / `iframes/`). Themes control visuals only; layout and
/// interaction stay consistent across clients. The MVP parses
/// `config.json` and exposes its light/dark colour tokens. Full CSS
/// application to Flutter widgets is a follow-up — Flutter does not
/// consume CSS directly, so each token must be mapped to a
/// Flutter [Color] by hand (see TODO below).
class ThemePack {
  ThemePack({
    required this.id,
    required this.name,
    this.version,
    this.lightColors = const <String, String>{},
    this.darkColors = const <String, String>{},
    this.css,
  });

  factory ThemePack.fromConfigJson(Map<String, dynamic> json) {
    Map<String, String> asStringMap(dynamic value) {
      if (value is! Map<String, dynamic>) return <String, String>{};
      return value.map(
        (String k, dynamic v) => MapEntry<String, String>(k, v.toString()),
      );
    }

    final Map<String, dynamic> colors =
        json['colors'] as Map<String, dynamic>? ?? <String, dynamic>{};
    return ThemePack(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      version: json['version'] as String?,
      lightColors: asStringMap(colors['light']),
      darkColors: asStringMap(colors['dark']),
      css: json['css'] as String?,
    );
  }

  final String id;
  final String name;
  final String? version;
  final Map<String, String> lightColors;
  final Map<String, String> darkColors;

  /// Raw `index.css` content, if bundled. Not applied in the MVP.
  final String? css;

  /// Look up a colour token, preferring the requested brightness.
  /// Returns a `#rrggbb` string, or null if the token is absent.
  String? color(String token, {bool dark = false}) {
    final Map<String, String> map = dark ? darkColors : lightColors;
    return map[token] ??
        (dark ? lightColors[token] : darkColors[token]);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      if (version != null) 'version': version,
      'colors': <String, dynamic>{
        'light': lightColors,
        'dark': darkColors,
      },
    };
  }

  String encode() => jsonEncode(toJson());

  static ThemePack decode(String source) {
    return ThemePack.fromConfigJson(
      jsonDecode(source) as Map<String, dynamic>,
    );
  }
}

// TODO: map ThemePack colour tokens to Flutter Color values and
// apply them in MaterialApp.theme / darkTheme. CSS in `index.css`
// cannot be applied directly in Flutter.
