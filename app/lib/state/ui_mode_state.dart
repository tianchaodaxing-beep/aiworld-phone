// The ways to use the app, side by side — the native interface, the
// official DSH Web in the app (网页模式), and the PC's own AIWorld through the
// Hong Kong relay (电脑 AI世界, lib/ui/phone/pc_view_page.dart).
//
// On Android every launch opens 电脑 AI世界 (lib/ui/phone/pc_home.dart): the
// phone's AIWorld is the PC's, the same conversations, with nothing to pick on
// the way in. A phone without complete relay settings gets the setup guide
// there instead ([relayReadyProvider]). The native interface and the web one
// stay behind 设置 › 界面 as a fallback: the phone tools run on the same engine.
// A switch there lasts until the app is closed. Elsewhere (no phone link) the
// choice is kept and the next launch opens straight into it
// (lib/ui/web/mode_home.dart).
//
// Both modes share one idea of "where you are": the active host
// (hosts_state.dart) and the current conversation (currentSessionProvider),
// which the web page keeps up to date while it is on screen
// (assets/web/dsh_web_state.js). Switching therefore lands on the same
// conversation on the same host.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../phone/link/phone_link.dart' show PhoneLinkConfig, phoneLinkProvider, phoneLinkSettingsKey;
import '../phone/link/phone_link_protocol.dart' show phoneLinkJson;
import 'android_features.dart' show operatingSystemProvider;
import 'web_target.dart';
import 'compose_inbox.dart';

/// Whether [os] opens 电脑 AI世界 on every launch: where the phone link (and so
/// the relay to the PC) exists.
bool pcHomeFirst(String os) => os == 'android';

/// 界面: the native interface, the official web one, or the PC's AIWorld.
enum UiMode {
  native,
  web,
  pc;

  /// Short name for the switch (设置 › 界面).
  String get label => switch (this) {
    native => appL10n.stateUiNative,
    web => appL10n.stateUiWeb,
    pc => appL10n.stateUiPc,
  };
}

/// The stored choice; [loaded] once read back at launch.
class UiModeState {
  const UiModeState({this.mode = UiMode.native, this.loaded = false});

  final UiMode mode;
  final bool loaded;

  bool get web => mode == UiMode.web;

  bool get pc => mode == UiMode.pc;
}

class UiModeController extends Notifier<UiModeState> {
  static const key = 'ui.mode';

  /// The phone link's saved relay settings (lib/phone/link/phone_link.dart).
  static const relaySettingsKey = phoneLinkSettingsKey;

  @override
  UiModeState build() {
    // Nothing to read back: the first frame is already 电脑 AI世界.
    if (pcHomeFirst(ref.watch(operatingSystemProvider))) return const UiModeState(mode: UiMode.pc, loaded: true);
    unawaited(_load());
    return const UiModeState();
  }

  Future<void> _load() async {
    var mode = UiMode.native;
    try {
      final prefs = await SharedPreferences.getInstance();
      mode = UiMode.values.asNameMap()[prefs.getString(key)] ?? UiMode.native;
    } catch (_) {
      // No preferences backend (tests) or an unreadable store: native.
    }
    // A switch made while reading back wins over the stored value.
    if (!state.loaded) state = UiModeState(mode: mode, loaded: true);
  }

  /// The phone link has complete relay settings, so 电脑 AI世界 can open.
  static bool relayReady(SharedPreferences prefs) {
    final saved = prefs.getString(relaySettingsKey);
    if (saved == null) return false;
    final json = phoneLinkJson(saved);
    return json != null && PhoneLinkConfig.fromJson(json).valid;
  }

  /// Switches and remembers it for the next launch.
  Future<void> set(UiMode mode) async {
    state = UiModeState(mode: mode, loaded: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, mode.name);
    } catch (_) {}
  }
}

final uiModeProvider = NotifierProvider<UiModeController, UiModeState>(UiModeController.new);

/// Whether 设置 › 界面 offers 电脑 AI世界: always where it is the home (it shows
/// the setup guide until the relay is set up), elsewhere only on a phone whose
/// relay is set up.
final pcModeAvailableProvider = FutureProvider.autoDispose<bool>((ref) async {
  if (pcHomeFirst(ref.watch(operatingSystemProvider))) return true;
  try {
    return UiModeController.relayReady(await SharedPreferences.getInstance());
  } catch (_) {
    return false;
  }
});

/// Whether the phone link has complete relay settings; null until known. Set
/// from the saved settings at first, then from the phone link whenever it
/// changes, so saving the relay settings opens 电脑 AI世界 in place of the
/// setup guide at once (lib/ui/phone/pc_home.dart).
class RelayReadyController extends Notifier<bool?> {
  @override
  bool? build() {
    final link = ref.watch(phoneLinkProvider);
    void changed() {
      if (link.loaded) state = link.config.valid;
    }

    link.addListener(changed);
    ref.onDispose(() => link.removeListener(changed));
    unawaited(_read());
    return null;
  }

  Future<void> _read() async {
    var ready = false;
    try {
      ready = UiModeController.relayReady(await SharedPreferences.getInstance());
    } catch (_) {
      // No preferences backend (tests) or an unreadable store: not set up.
    }
    // The phone link may have answered while the store was read.
    if (ref.mounted) state ??= ready;
  }
}

final relayReadyProvider = NotifierProvider<RelayReadyController, bool?>(RelayReadyController.new);

/// Something outside the web page asks it to show [target] (a share, a
/// launcher shortcut, 「在网页版打开」 from a native page): the web home takes
/// it as soon as its page can.
class WebOpenRequest {
  WebOpenRequest(this.target, {this.compose});

  final DshWebTarget target;

  /// Text and files for the composer of the conversation [target] opens.
  final ComposeRequest? compose;
}

/// The latest [WebOpenRequest] the web home has not taken yet.
class WebOpenController extends Notifier<WebOpenRequest?> {
  @override
  WebOpenRequest? build() => null;

  void request(DshWebTarget target, {ComposeRequest? compose}) => state = WebOpenRequest(target, compose: compose);

  /// The web home took [request] (a newer one stays).
  void taken(WebOpenRequest request) {
    if (identical(state, request)) state = null;
  }
}

final webOpenProvider = NotifierProvider<WebOpenController, WebOpenRequest?>(WebOpenController.new);
