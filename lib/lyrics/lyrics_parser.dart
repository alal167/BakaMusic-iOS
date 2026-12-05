// Word-by-word lyrics parsing, reusing the desktop formats:
// LRC, TTML, YRC, QRC and ESLRC.
//
// Only the parsing is implemented here. Rendering (the AMLL-style
// two-column view, dynamic background) is UI work in the player
// screen and is intentionally minimal in the MVP.

class LyricsWord {
  const LyricsWord({required this.text, required this.start, this.end});

  final String text;
  final Duration start;
  final Duration? end;
}

class LyricsLine {
  const LyricsLine({
    required this.text,
    required this.start,
    this.end,
    this.words = const <LyricsWord>[],
    this.translation,
    this.romanization,
  });

  final String text;
  final Duration start;
  final Duration? end;
  final List<LyricsWord> words;
  final String? translation;
  final String? romanization;
}

class ParsedLyrics {
  const ParsedLyrics({required this.lines, required this.format});

  final List<LyricsLine> lines;
  final String format;

  /// The line active at [position], or null before the first line.
  LyricsLine? lineAt(Duration position) {
    LyricsLine? current;
    for (final LyricsLine line in lines) {
      if (line.start <= position) {
        current = line;
      } else {
        break;
      }
    }
    return current;
  }

  /// The word active at [position] within [line], or null.
  LyricsWord? wordAt(LyricsLine line, Duration position) {
    LyricsWord? current;
    for (final LyricsWord word in line.words) {
      if (word.start <= position) {
        current = word;
      } else {
        break;
      }
    }
    return current;
  }
}

Duration _parseLrcTime(String mm, String ss, String frac) {
  final int minutes = int.tryParse(mm) ?? 0;
  final double seconds = double.tryParse('$ss.$frac') ?? 0;
  return Duration(milliseconds: ((minutes * 60 + seconds) * 1000).round());
}

/// Parse `[mm:ss.xx] text` LRC. Lines without a timestamp are ignored.
/// Multiple timestamps on one line are expanded into separate lines.
ParsedLyrics parseLrc(String source) {
  final List<LyricsLine> lines = <LyricsLine>[];
  final RegExp timeTag = RegExp(r'\[(\d+):(\d+)\.(\d+)\]');
  for (final String rawLine in source.split('\n')) {
    final String line = rawLine.trim();
    if (line.isEmpty) continue;
    final Iterable<RegExpMatch> matches = timeTag.allMatches(line);
    if (matches.isEmpty) continue;
    final String text = line.replaceAll(timeTag, '').trim();
    for (final RegExpMatch match in matches) {
      lines.add(
        LyricsLine(
          text: text,
          start: _parseLrcTime(
            match.group(1)!,
            match.group(2)!,
            match.group(3)!,
          ),
        ),
      );
    }
  }
  lines.sort((LyricsLine a, LyricsLine b) => a.start.compareTo(b.start));
  return ParsedLyrics(lines: lines, format: 'LRC');
}

/// Parse a TTML document (subset): `<p begin="00:00:01.000"
/// end="00:00:03.000">text</p>` and word-level `<span begin="...">`.
/// Full TTML styling / ruby / translation attributes are out of scope
/// for the MVP — text and timing are preserved, styling is not.
ParsedLyrics parseTtml(String source) {
  final List<LyricsLine> lines = <LyricsLine>[];
  final RegExp pTag = RegExp(
    r'<p[^>]*begin="([^"]+)"(?:[^>]*end="([^"]+)")?[^>]*>(.*?)</p>',
    dotAll: true,
  );
  final RegExp spanTag = RegExp(
    r'<span[^>]*begin="([^"]+)"(?:[^>]*end="([^"]+)")?[^>]*>(.*?)</span>',
    dotAll: true,
  );
  final RegExp tagStrip = RegExp(r'<[^>]+>');
  for (final RegExpMatch p in pTag.allMatches(source)) {
    final String rawText = p.group(3) ?? '';
    final List<LyricsWord> words = <LyricsWord>[];
    for (final RegExpMatch span in spanTag.allMatches(rawText)) {
      words.add(
        LyricsWord(
          text: (span.group(3) ?? '').replaceAll(tagStrip, '').trim(),
          start: _parseTtmlTime(span.group(1) ?? '0'),
          end: span.group(2) == null ? null : _parseTtmlTime(span.group(2)!),
        ),
      );
    }
    lines.add(
      LyricsLine(
        text: rawText.replaceAll(tagStrip, '').trim(),
        start: _parseTtmlTime(p.group(1) ?? '0'),
        end: p.group(2) == null ? null : _parseTtmlTime(p.group(2)!),
        words: words,
      ),
    );
  }
  lines.sort((LyricsLine a, LyricsLine b) => a.start.compareTo(b.start));
  return ParsedLyrics(lines: lines, format: 'TTML');
}

Duration _parseTtmlTime(String value) {
  // Accept "00:01:02.300", "62.300s" and plain seconds.
  final String v = value.trim();
  if (v.endsWith('s')) {
    final double seconds = double.tryParse(v.substring(0, v.length - 1)) ?? 0;
    return Duration(milliseconds: (seconds * 1000).round());
  }
  final List<String> parts = v.split(':');
  double seconds = 0;
  for (final String part in parts) {
    seconds = seconds * 60 + (double.tryParse(part) ?? 0);
  }
  return Duration(milliseconds: (seconds * 1000).round());
}

/// Parse YRC / QRC / ESLRC-style lines:
/// `[1234,567]word(0,100)word(100,200)` — times in milliseconds,
/// followed by `word(start,duration)` groups. Falls back to treating
/// the whole line as plain text at the line timestamp when no word
/// groups are present.
ParsedLyrics parseYrc(String source, {String format = 'YRC'}) {
  final List<LyricsLine> lines = <LyricsLine>[];
  final RegExp lineTag = RegExp(r'^\[(\d+),(\d+)\](.*)$');
  final RegExp wordTag = RegExp(r'([^(]+)\((\d+),(\d+)\)');
  for (final String rawLine in source.split('\n')) {
    final String line = rawLine.trim();
    if (line.isEmpty) continue;
    final RegExpMatch? match = lineTag.firstMatch(line);
    if (match == null) continue;
    final int startMs = int.tryParse(match.group(1)!) ?? 0;
    final String body = match.group(3) ?? '';
    final List<LyricsWord> words = <LyricsWord>[];
    final StringBuffer textBuffer = StringBuffer();
    for (final RegExpMatch word in wordTag.allMatches(body)) {
      final String wordText = (word.group(1) ?? '').trim();
      final int wordStart = int.tryParse(word.group(2)!) ?? 0;
      final int wordDuration = int.tryParse(word.group(3)!) ?? 0;
      words.add(
        LyricsWord(
          text: wordText,
          start: Duration(milliseconds: wordStart),
          end: Duration(milliseconds: wordStart + wordDuration),
        ),
      );
      textBuffer.write(wordText);
    }
    lines.add(
      LyricsLine(
        text: textBuffer.isEmpty ? body.trim() : textBuffer.toString(),
        start: Duration(milliseconds: startMs),
        words: words,
      ),
    );
  }
  lines.sort((LyricsLine a, LyricsLine b) => a.start.compareTo(b.start));
  return ParsedLyrics(lines: lines, format: format);
}

/// Auto-detect the format from the content and parse it.
ParsedLyrics parseLyrics(String source, {String? hintFormat}) {
  final String trimmed = source.trimLeft();
  if (hintFormat != null) {
    switch (hintFormat.toUpperCase()) {
      case 'LRC':
        return parseLrc(source);
      case 'TTML':
        return parseTtml(source);
      case 'YRC':
      case 'QRC':
      case 'ESLRC':
        return parseYrc(source, format: hintFormat.toUpperCase());
    }
  }
  if (trimmed.startsWith('<tt') || trimmed.startsWith('<?xml')) {
    return parseTtml(source);
  }
  if (RegExp(r'^\[\d+,\d+\]').hasMatch(trimmed)) {
    return parseYrc(source);
  }
  return parseLrc(source);
}
