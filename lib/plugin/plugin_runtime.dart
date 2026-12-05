// Plugin execution runtime — interface + honest stubs.
//
// The desktop app runs V2 plugins in a standalone Rust QuickJS
// service (`plugin-runtime/` in the desktop repo). That service
// does NOT exist on iOS in this MVP, and this file does not pretend
// otherwise.
//
// Two real paths forward (see README.md):
// 1. Dart QuickJS — run plugin JS in-process via a Dart QuickJS
//    binding. Simpler to ship, needs a vetted binding.
// 2. Rust + FFI — compile the desktop Rust QuickJS service as an
//    iOS static library and call it over dart:ffi. Closer to the
//    desktop, more build work.
//
// Until one of those is implemented, [PluginRuntime] throws
// [UnimplementedError] with a clear message. The rest of the app
// (search, playback resolution) must handle that gracefully and
// must never claim a plugin ran when it did not.

/// A single call into a plugin: method name + JSON arguments.
class PluginCall {
  const PluginCall(this.method, this.arguments);

  final String method;
  final Map<String, dynamic> arguments;
}

abstract class PluginRuntime {
  Future<Map<String, dynamic>> call(
    String pluginId,
    PluginCall call,
  );

  Future<void> dispose();
}

/// Stub 1 — Dart QuickJS. Not implemented in the MVP.
class DartQuickJsRuntime implements PluginRuntime {
  @override
  Future<Map<String, dynamic>> call(
    String pluginId,
    PluginCall call,
  ) {
    throw UnimplementedError(
      'Dart QuickJS plugin runtime is not implemented yet. '
      'Plugin "$pluginId" was not executed. '
      'See README.md "Plugin runtime — the honest stub".',
    );
  }

  @override
  Future<void> dispose() async {}
}

/// Stub 2 — Rust QuickJS via FFI. Not implemented in the MVP.
/// The desktop Rust service would need to be built as an iOS
/// static library first; there is no such library in this repo.
class RustFfiPluginRuntime implements PluginRuntime {
  @override
  Future<Map<String, dynamic>> call(
    String pluginId,
    PluginCall call,
  ) {
    throw UnimplementedError(
      'Rust QuickJS FFI plugin runtime is not implemented yet. '
      'No iOS Rust library is bundled. '
      'See README.md "Plugin runtime — the honest stub".',
    );
  }

  @override
  Future<void> dispose() async {}
}
