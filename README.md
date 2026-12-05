# BakaMusic iOS — Flutter MVP (0.1.0)

A Flutter port skeleton of the BakaMusic desktop music player
(Electron / React / TypeScript, https://github.com/Zencok/BakaMusic).
This is an MVP skeleton, not a finished player and not an official
BakaMusic release.

**Distribution: self-sign / sideload only. No TestFlight, no App Store
submission — by the owner's explicit decision (2026-12-05).**

Plugin code can be downloaded and executed, which is very likely to
be rejected by App Store review. Do not attempt an App Store
submission with the plugin system as designed. Sideload it yourself
instead (see "Self-signing" below).

**No online music source is bundled.** Like the desktop app, this
player ships no music source. Content arrives only through V2
plugins the user chooses and installs. No plugin credentials, music
source URLs, or copyrighted content are included in this repo.

## What works in the MVP

- **Playback (local + plugin-resolved online audio):** `media_kit`
  first (libmpv/FFmpeg, closest to the desktop libmpv + LibreMPEG
  core), `just_audio` + AVPlayer as a fallback engine
  (`lib/player/player_service.dart`). Switch engines with
  `PlayerService.useFallbackEngine()`.
- **Playlists / favorites / listening stats:** V5 entity IDs, same
  JSON shape as the desktop app, persisted locally
  (`lib/playlist/`). A playlist created here can round-trip through
  a V5 backup shared with the desktop app.
- **Search + lyrics:** search delegates to installed V2 content
  plugins (`lib/services/search_service.dart`); LRC / TTML / YRC /
  QRC / ESLRC word-by-word parsing is implemented and unit-tested
  (`lib/lyrics/lyrics_parser.dart`).
- **V2 plugin download/install:** download a plugin manifest by URL,
  validate it, store it on disk, list / uninstall
  (`lib/plugin/plugin_service.dart`). V2 manifest and subscription
  JSON formats are reused verbatim from desktop.
- **V5 backup import:** restore playlists / favorites / stats first,
  then re-download each plugin from its saved URL; a plugin failure
  is reported per plugin and does not block the restore
  (`lib/backup/`).
- **Theme contract:** `bakamusic-theme@2` `config.json` parsing
  (`lib/theme/theme_pack.dart`). Colour tokens are parsed; mapping
  them onto Flutter widgets is a follow-up.
- **iOS shell:** `ios/Runner/Info.plist` declares the `audio`
  background mode, so playback continues in the background.

## What is stubbed (do not treat as working)

- **Plugin execution runtime:** the desktop Rust QuickJS service
  does not exist on iOS here. `lib/plugin/plugin_runtime.dart`
  contains two honest stubs — Dart QuickJS and Rust + FFI — both
  throw `UnimplementedError`. Search / resolve calls therefore
  fail cleanly until a runtime is implemented. Nothing in this
  skeleton fakes a plugin result.
- **Background audio / Now Playing:** the `audio` background mode
  is declared, but lock-screen metadata, Control Center and
  Picture-in-Picture are not wired. See `NowPlayingService` in
  `lib/player/player_service.dart` (TODO).
- **MV, Dolby / Atmos, song recognition, WebDAV:** out of scope
  for the MVP. They are not implemented; there are no stubs that
  pretend otherwise.
- **Theme CSS:** `index.css` in a theme pack is parsed as a string
  only. Flutter does not consume CSS; tokens must be mapped to
  Flutter colours by hand.

## Project layout

```
lib/
  main.dart                 App entry, Library / Search / Plugins / Settings tabs
  player/
    track.dart              Track model (V5 entity ID)
    player_service.dart     media_kit primary + just_audio fallback, queue
  playlist/
    playlist.dart           Playlist / Favorite / ListeningStats (V5)
    playlist_repository.dart  SharedPreferences persistence, V5 export/import
  lyrics/
    lyrics_parser.dart      LRC / TTML / YRC / QRC / ESLRC, word timing
  plugin/
    plugin_manifest.dart    V2 manifest, capabilities, subscription JSON
    plugin_service.dart     Download / validate / install / list plugins
    plugin_runtime.dart     STUB — Dart QuickJS / Rust FFI (throws)
  backup/
    backup_v5.dart          V5 backup model (V1–V4 accepted, V5 written)
    backup_service.dart     Export / import, per-plugin restore failures
  theme/
    theme_pack.dart         bakamusic-theme@2 config.json parsing
  services/
    search_service.dart     Search via installed V2 plugins
test/
  lyrics_parser_test.dart
  backup_v5_test.dart
  plugin_manifest_test.dart
ios/
  Runner/Info.plist         audio background mode
  Runner/AppDelegate.swift  FlutterAppDelegate
  Podfile                   iOS 13.0+, use_frameworks
```

## Build without a Mac — primary path (GitHub Actions)

**You do not need a Mac.** The owner has no Mac, so this is the
primary build path. GitHub's macOS runner does the build instead.

1. Push this project to a GitHub repository (any name, e.g.
   `BakaMusic-iOS`). The workflow file is already in the repo:
   `.github/workflows/ios-ipa.yml`.
2. On GitHub, open the **Actions** tab → **Build unsigned iOS IPA**
   → **Run workflow** (it also runs automatically on every push
   to `main`).
3. Wait for the run to finish (about 10–20 minutes the first
   time). Open the finished run and download the artifact named
   **`bakamusic-ios-unsigned-ipa`** — it contains an unsigned
   `.ipa` file. Artifacts are kept for 7 days, so download it
   promptly.
4. Self-sign that IPA on Windows / iPhone — see
   "Self-signing" below. No Apple Developer account, certificate,
   or signing secret is needed to run the workflow itself, and
   none is stored in this repo.

What the workflow does, in order: check out the code, install
Flutter 3.24.5, `flutter pub get`, `flutter analyze`,
`flutter test`, then `flutter build ipa --release --no-codesign`,
and upload `build/ios/ipa/*.ipa` as the artifact. If any step
fails, the run log shows exactly which one.

## Build on a Mac with Xcode — alternative path

Only if you have access to a Mac. This Linux VM cannot build an
iOS app — there is no macOS / Xcode here, so **no IPA was built
and none is claimed**. On a Mac:

```sh
# 1. Install Flutter (stable) and Xcode, then:
flutter doctor          # fix any missing iOS toolchain items first
cd bakamusic_ios
flutter pub get
cd ios && pod install && cd ..

# 2. Run on a connected iPhone (debug, signed with your Apple ID):
flutter run

# 3. Release build for sideloading:
flutter build ios --release
```

Minimum: Xcode with iOS 13.0+ SDK, a free or paid Apple ID.
`media_kit` pulls its iOS libmpv libraries via CocoaPods; the
first `pod install` downloads them, so allow a few minutes.

## Self-signing (sideloading, no TestFlight)

No Mac is needed for this either. Use the unsigned `.ipa` from
the GitHub Actions artifact above.

### Option A — AltStore (recommended, Windows or Mac)

1. Install AltStore on your Windows PC and on your iPhone
   (follow AltStore's own setup guide; it installs AltServer on
   the PC and the AltStore app on the phone).
2. Download the unsigned `.ipa` from the GitHub Actions artifact
   and save it on the PC.
3. In AltStore on the iPhone, open My Apps → **+** → pick the
   `.ipa` file. Sign in with your own Apple ID when AltStore
   asks — use a dedicated Apple ID for sideloading, not your
   main account. Never put your Apple ID or password in this
   repo or in the workflow.
4. AltStore signs the app with your personal certificate and
   installs it. It refreshes the signature automatically while
   your PC is on the same Wi-Fi, so the 7-day free-account
   expiry is handled for you.

### Option B — Sideloadly (Windows)

1. Install Sideloadly on Windows, connect your iPhone by USB.
2. Drag the unsigned `.ipa` into Sideloadly, enter your Apple ID
   when asked, and press Start. Sideloadly signs and installs it.
3. On the iPhone, trust the developer certificate the first time:
   Settings → General → VPN & Device Management → trust your
   Apple ID. Re-sign every 7 days on a free Apple ID.

### Option C — Xcode on a Mac (alternative only)

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select the Runner target → Signing & Capabilities.
3. Tick "Automatically manage signing", pick your Team (your
   Apple ID). Change the Bundle Identifier to something unique
   you own, e.g. `com.yourname.bakamusic` — do not ship with the
   placeholder `com.example.bakamusic_ios`.
4. Connect your iPhone, select it as the run destination, and
   press Run. Xcode installs the app signed with your personal
   certificate.
5. On the iPhone, trust the developer certificate the first time
   (as in Option B, step 3).

Free Apple ID (personal team):
- Apps expire after 7 days and must be re-installed / re-signed.
- Limited to a small number of app IDs / devices.

Paid Apple Developer Program ($99/year):
- 1-year certificates, more devices, TestFlight access — but this
  project deliberately does **not** use TestFlight or the App Store,
  so a paid account is not required to build or sideload it.

## Verify on Linux (what was / was not checked here)

On the Linux VM used to build this skeleton, Flutter 3.24.5 was
installed and `flutter pub get`, `flutter analyze` and
`flutter test` were run (see the build report for the exact
result). iOS compilation was **not** possible here — no macOS, no
Xcode, no iOS SDK — so the first real iOS build must happen in
GitHub Actions (the primary path above) or on a Mac. Run the unit
tests with:

```sh
flutter test
```

2026-12-05 fix, before the first push: the first delivery was
missing the generated iOS platform files (`ios/Runner.xcodeproj`,
storyboards, asset catalogs), so `flutter build ipa` would have
failed in GitHub Actions. They were regenerated with
`flutter create --platforms=ios` — the existing custom
`Info.plist` (audio background mode), `Podfile` (iOS 13.0) and
`AppDelegate.swift` came out byte-identical. Two further fixes in
the same pass: `main()` now calls `MediaKit.ensureInitialized()`
before any player is created, and `PlayerService` creates its
media_kit engine lazily so the home screen can build before that
init; the template widget test (which referenced a non-existent
`MyApp`) was replaced with a smoke test that boots the app to the
Library tab. After the fix: `flutter analyze` clean, all 10 tests
pass on Linux. The first real iOS build still has to happen in
GitHub Actions or on a Mac.

## Reuse / rewrite (from the 2026-12-04 technical assessment)

- Reused: V5 backup format + entity IDs; V2 plugin manifest /
  subscription JSON; `bakamusic-theme@2`; LRC/TTML/YRC/QRC/ESLRC
  lyrics parsing; product design (two player layouts, library
  model).
- Rewritten: Electron (`src/main/`, `src/preload/`,
  `src/renderer/`), IPC, desktop libmpv runtime → media_kit /
  just_audio, Rust QuickJS service → Dart QuickJS / Rust FFI stub,
  Windows SMTC / macOS MediaPlayer / Linux MPRIS2 → iOS
  background audio stubs.
- License: the desktop project is AGPL-3.0-only. This derivative
  skeleton is provided under the same AGPL-3.0-only terms; keep
  copyright / licence notices when redistributing, and do not
  bundle any third-party music, lyrics or artwork.

## Next steps

1. Push to GitHub, run the Actions workflow, download the
   unsigned IPA, and self-sign it with AltStore / Sideloadly.
   If the workflow fails, read the failing step in the run log —
   the first likely culprits are a media_kit / CocoaPods version
   drift or a Flutter version mismatch.
2. Implement one plugin runtime (Dart QuickJS is the simpler
   first step) and run one real V2 content plugin end-to-end:
   search → resolve → play.
3. Wire Now Playing / lock-screen metadata.
4. Map theme-pack colour tokens onto Flutter themes.
5. Then, only if wanted: MV, Dolby/Atmos, song recognition,
   WebDAV, PiP.
