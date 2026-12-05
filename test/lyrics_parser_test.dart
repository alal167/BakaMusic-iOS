import 'package:bakamusic_ios/lyrics/lyrics_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseLrc expands timestamps and finds the current line', () {
    const String lrc = '[00:01.00]first line\n[00:05.50]second line\n';
    final ParsedLyrics parsed = parseLrc(lrc);
    expect(parsed.lines.length, 2);
    expect(parsed.lines[0].text, 'first line');
    expect(parsed.lines[0].start, const Duration(seconds: 1));
    expect(parsed.lineAt(const Duration(seconds: 3))?.text, 'first line');
    expect(parsed.lineAt(const Duration(seconds: 6))?.text, 'second line');
  });

  test('parseYrc extracts word timing', () {
    const String yrc = '[1000,2000]hello(0,500)world(500,500)\n';
    final ParsedLyrics parsed = parseYrc(yrc);
    expect(parsed.lines.length, 1);
    expect(parsed.lines[0].text, 'helloworld');
    expect(parsed.lines[0].words.length, 2);
    expect(parsed.lines[0].words[1].text, 'world');
    expect(parsed.lines[0].words[1].start, const Duration(milliseconds: 500));
  });

  test('parseTtml extracts p timing and text', () {
    const String ttml =
        '<tt><body><div><p begin="00:00:02.000" end="00:00:04.000">hello</p></div></body></tt>';
    final ParsedLyrics parsed = parseTtml(ttml);
    expect(parsed.lines.length, 1);
    expect(parsed.lines[0].text, 'hello');
    expect(parsed.lines[0].start, const Duration(seconds: 2));
  });

  test('parseLyrics auto-detects LRC', () {
    final ParsedLyrics parsed = parseLyrics('[00:01.00]hi\n');
    expect(parsed.format, 'LRC');
    expect(parsed.lines.length, 1);
  });
}
