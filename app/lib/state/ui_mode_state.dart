// The ways to use the app, side by side — the native interface, the
// official DSH Web in the app (网页模式), and the PC's own AIWorld through the
// Hong Kong relay (电脑 AI世界, lib/ui/phone/pc_view_page.dart). The choice is
// kept and the next launch opens straight into it (lib/ui/web/mode_home.dart).
//
// A phone whose relay settings are complete opens 电脑 AI世界 once on its own:
// the owner asked for the phone's AIWorld to be the PC's, with no 「连接」 step
// in between (2026-12-06 22:02:30, Q-20261206-513). Any later choice is kept.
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
import '../phone/link/phone_link.dart' show PhoneLinkConfig, phoneLinkSettingsKey;
import '../phone/link/phone_link_protocol.dart' show phoneLinkJson;
import 'web_target.dart';
import 'compose_inbox.dart';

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

  /// Set once 电脑 AI世界 has been opened on its own, so it happens one time.
  static const pcOfferedKey = 'ui.mode.pc_offered';

  /// The phone link's saved relay settings (lib/phone/link/phone_link.dart).
  static const relaySettingsKey = phoneLinkSettingsKey;

  @override
  UiModeState build() {
    unawaited(_load());
    return const UiModeState();
  }

  Future<void> _load() async {
    var mode = UiMode.native;
    SharedPreferences? prefs;
    var offer = false;
    try {
      prefs = await SharedPreferences.getInstance();
      mode = UiMode.values.asNameMap()[prefs.getString(key)] ?? UiMode.native;
      offer = mode == UiMode.native && prefs.getBool(pcOfferedKey) != true && relayReady(prefs);
      if (offer) mode = UiMode.pc;
    } catch (_) {
      // No preferences backend (tests) or an unreadable store: native.
    }
    // A switch made while reading back wins over the stored value; the offer
    // counts as made either way, so it never overrides a choice later.
    final chosen = state.loaded;
    if (!chosen) state = UiModeState(mode: mode, loaded: true);
    if (!offer || prefs == null) return;
    try {
      // The mark first: a launch that stops between the two writes stays put.
      await prefs.setBool(pcOfferedKey, true);
      // A switch made after the first frame is already stored: keep it.
      if (!chosen && state.mode == mode) await prefs.setString(key, mode.name);
    } catch (_) {
      // Not kept: the next launch offers it again.
    }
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

/// Whether 设置 › 界面 offers 电脑 AI世界: only on a phone whose relay is set up.
final pcModeAvailableProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    return UiModeController.relayReady(await SharedPreferences.getInstance());
  } catch (_) {
    return false;
  }
});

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
