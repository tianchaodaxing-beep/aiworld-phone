import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../remote/link_status.dart';
import '../../remote/ssh/ssh_host_config.dart';
import '../../remote/ssh/ssh_transport.dart';
import '../../secrets/secure_storage.dart';
import '../pc_view/pc_view_link.dart';
import 'phone_link_protocol.dart';

enum PhoneLinkStatus { off, connecting, online, retrying, screenLocked, idle, configuration, fingerprint }

class PhoneLinkConfig {
  const PhoneLinkConfig({
    this.enabled = false,
    this.host = '',
    this.sshPort = 22,
    this.user = '',
    this.remotePort = 22410,
    this.fingerprint = '',
  });

  final bool enabled;
  final String host;
  final int sshPort;
  final String user;
  final int remotePort;
  final String fingerprint;

  bool get valid =>
      host.isNotEmpty &&
      !host.contains(RegExp(r'\s|/|@')) &&
      user.isNotEmpty &&
      !user.contains(RegExp(r'\s|@|/')) &&
      sshPort >= 1 &&
      sshPort <= 65535 &&
      remotePort >= 1 &&
      remotePort <= 65535 &&
      RegExp(r'^SHA256:[A-Za-z0-9+/]{43}$').hasMatch(fingerprint);

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'host': host,
    'sshPort': sshPort,
    'user': user,
    'remotePort': remotePort,
    'fingerprint': fingerprint,
  };

  factory PhoneLinkConfig.fromJson(Map<String, Object?> map) => PhoneLinkConfig(
    enabled: map['enabled'] == true,
    host: map['host'] as String? ?? '',
    sshPort: map['sshPort'] as int? ?? 22,
    user: map['user'] as String? ?? '',
    remotePort: map['remotePort'] as int? ?? 22410,
    fingerprint: map['fingerprint'] as String? ?? '',
  );
}

final phoneLinkProvider = Provider<PhoneLink>((ref) {
  final link = PhoneLink();
  ref.onDispose(link.dispose);
  return link;
});

/// Where the phone link keeps its relay settings (app preferences, no secret);
/// 界面 reads it to offer 电脑 AI世界 (lib/state/ui_mode_state.dart).
const phoneLinkSettingsKey = 'phone_link.settings';

/// What the settings page shows for the standing grant.
enum StandingGrantView { active, paused, notificationsOff, revoked, expired }

/// Result of an owner-initiated standing-grant resume on the phone.
enum StandingResumeOutcome { resumed, locked, notificationsOff, notActive, saveFailed, failed }

/// Parses the native `standingResume` reply (structured map, or legacy bool).
StandingResumeOutcome parseStandingResumeOutcome(Object? raw) {
  if (raw is Map<Object?, Object?>) {
    if (raw['ok'] == true && raw['paused'] != true) return StandingResumeOutcome.resumed;
    return switch (raw['reason']) {
      'locked' => StandingResumeOutcome.locked,
      'notifications_off' => StandingResumeOutcome.notificationsOff,
      'not_active' => StandingResumeOutcome.notActive,
      'save_failed' => StandingResumeOutcome.saveFailed,
      _ => StandingResumeOutcome.failed,
    };
  }
  if (raw == true) return StandingResumeOutcome.resumed;
  return StandingResumeOutcome.failed;
}

/// The native reply checked against the reloaded status. When the reload failed
/// ([pausedAfterReload] is null) the reply's own `paused` field decides, so a resume that worked
/// is not reported as failed.
StandingResumeOutcome resolveStandingResume(Object? raw, bool? pausedAfterReload) {
  final outcome = parseStandingResumeOutcome(raw);
  final paused = pausedAfterReload ?? (raw is Map<Object?, Object?> ? raw['paused'] == true : raw != true);
  return outcome == StandingResumeOutcome.resumed && paused ? StandingResumeOutcome.failed : outcome;
}

/// Owns the forwarding connection, without creating a listening socket on the phone.
class PhoneLink extends ChangeNotifier {
  static const _native = MethodChannel('dsh/phone-link');
  static const _vault = AppSecureStorage();
  static const _settingsKey = phoneLinkSettingsKey;
  static const _privateKey = 'phone_link.ssh';
  static const _tokenKey = 'phone_link.bearer';
  static const _idleTime = Duration(minutes: 3);
  static const _handshakeTime = Duration(seconds: 10);

  PhoneLinkConfig config = const PhoneLinkConfig();
  PhoneLinkStatus status = PhoneLinkStatus.off;
  bool loaded = false;
  bool paired = false;
  String? publicKey;

  Future<void>? _loading;
  Future<String>? _makingKey;
  Future<void> Function(String, String, bool Function())? update;
  bool standingGranted = false;
  bool standingNoExpiry = true;
  bool standingPaused = false;
  bool standingNotificationsOff = false;
  bool standingRevoked = false;
  bool standingExpired = false;

  /// Wall-clock deadline of a timed grant in milliseconds; 0 when there is none.
  int standingExpiresAt = 0;
  String Function(PhoneLinkStatus)? label;
  int _generation = 0;
  int _attempt = 0;
  int _busy = 0;
  bool _unlocked = false;
  bool _disposed = false;
  bool _started = false;
  Timer? _retry;
  Timer? _idle;
  Timer? _ping;
  DartSshTransport? _ssh;
  StreamSubscription<TunnelChannel>? _forward;
  TunnelChannel? _peer;
  String? _session;
  bool _checkingUpdate = false;

  Future<void> start() => _loading ??= _load();

  Future<void> _load() async {
    if (_disposed) return;
    _started = true;
    _native.setMethodCallHandler(_event);
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_settingsKey);
      if (saved != null) config = PhoneLinkConfig.fromJson(phoneLinkJson(saved) ?? {});
      paired = await _vault.read(key: _tokenKey) != null;
      if (_disposed) return;
      loaded = true;
      notifyListeners();
      if (config.enabled) await resume();
    } on Object {
      if (_disposed) return;
      loaded = true;
      _setStatus(PhoneLinkStatus.configuration);
    }
  }

  Future<Object?> _event(MethodCall event) async {
    if (_disposed) return null;
    if (event.method == 'standingChanged') {
      _applyStandingStatus(event.arguments);
      return null;
    }
    if (!config.enabled) return null;
    switch (event.method) {
      case 'screen':
        _unlocked = event.arguments == true;
        if (!_unlocked) {
          _closeTransport();
          _setStatus(PhoneLinkStatus.screenLocked);
        } else if (status == PhoneLinkStatus.screenLocked) {
          await resume();
        }
      case 'expired':
        if (event.arguments == _session) _peer?.destroy();
    }
    return null;
  }

  Future<void> save(PhoneLinkConfig next) async {
    final prefs = await SharedPreferences.getInstance();
    if (next.enabled && (!next.valid || !paired)) throw StateError('Phone link configuration incomplete');
    if (!await prefs.setString(_settingsKey, jsonEncode(next.toJson()))) throw StateError('Settings not saved');
    if (_disposed) return;
    config = next;
    _closeTransport();
    if (next.enabled) {
      await resume();
    } else {
      await _native.invokeMethod<void>('disable');
      _setStatus(PhoneLinkStatus.off);
    }
  }

  /// Only the current settings action receives the newly minted bearer.
  Future<String> pair() async {
    final bytes = _randomBytes(32);
    final token = base64Url.encode(bytes).replaceAll('=', '');
    _closeTransport();
    final wasEnabled = config.enabled;
    if (wasEnabled) await _native.invokeMethod<void>('disable');
    await _vault.write(key: _tokenKey, value: token);
    if (_disposed) return token;
    paired = true;
    notifyListeners();
    if (wasEnabled) await resume();
    return token;
  }

  Future<String> ensurePublicKey() async {
    await (_makingKey ??= _loadOrCreatePrivateKey().whenComplete(() => _makingKey = null));
    return publicKey!;
  }

  Future<String> _loadOrCreatePrivateKey() async {
    var pem = await _vault.read(key: _privateKey);
    final SSHKeyPair identity;
    if (pem == null) {
      final keyPair = await Ed25519().newKeyPairFromSeed(_randomBytes(32));
      final data = await keyPair.extract();
      final public = Uint8List.fromList(data.publicKey.bytes);
      identity = OpenSSHEd25519KeyPair(public, Uint8List.fromList([...data.bytes, ...public]), 'aiworld-phone');
      pem = identity.toPem();
      await _vault.write(key: _privateKey, value: pem);
    } else {
      identity = SSHKeyPair.fromPem(pem).single;
    }
    publicKey = '${identity.type} ${base64Encode(identity.toPublicKey().encode())} aiworld-phone';
    return pem;
  }

  /// 电脑对话's own SSH login to the relay: this link's key and saved host
  /// fingerprint, separate from the phone tools' connection.
  Future<SshTransport> connectRelay() async {
    await start();
    final settings = config;
    if (!settings.valid) throw const PcViewNotConfigured();
    final pem = await (_makingKey ??= _loadOrCreatePrivateKey().whenComplete(() => _makingKey = null));
    var mismatch = false;
    try {
      return await DartSshTransport.connect(
        SshConnectParams(
          host: settings.host,
          port: settings.sshPort,
          username: settings.user,
          auth: SshAuthMethod.privateKey,
          secrets: SshSecrets(privateKey: pem),
          compression: false,
          connectTimeout: const Duration(seconds: 10),
        ),
        (key) => !(mismatch = key.fingerprint != settings.fingerprint),
      );
    } on HostLinkError catch (error) {
      if (mismatch) throw const PcViewFingerprintMismatch();
      // The relay turned this phone's key away: retrying would only repeat it.
      if (error.kind == HostLinkErrorKind.authFailed || error.kind == HostLinkErrorKind.badPrivateKey) {
        throw const PcViewLoginRefused();
      }
      rethrow;
    } on Object {
      if (mismatch) throw const PcViewFingerprintMismatch();
      rethrow;
    }
  }

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(List.generate(length, (_) => random.nextInt(256)));
  }

  /// [openSettings] also opens the app's notification settings when permission is already granted
  /// but notifications are off.
  Future<void> requestNotificationPermission({bool openSettings = false}) =>
      _native.invokeMethod<void>('notificationPermission', openSettings ? {'settings': true} : null);

  Future<void> resume() async {
    if (_disposed || !config.enabled) return;
    _closeTransport();
    final generation = _generation;
    _attempt = 0;
    try {
      _unlocked = await _native.invokeMethod<bool>('enable') == true;
    } on PlatformException {
      if (generation == _generation) _setStatus(PhoneLinkStatus.configuration);
      return;
    }
    if (generation != _generation) return;
    if (!_unlocked) {
      _setStatus(PhoneLinkStatus.screenLocked);
    } else if (!config.valid || !paired) {
      _setStatus(PhoneLinkStatus.configuration);
    } else {
      unawaited(_connect(generation));
    }
  }

  Future<void> _connect(int generation) async {
    if (generation != _generation || !_unlocked || !config.enabled) return;
    _setStatus(PhoneLinkStatus.connecting);
    final settings = config;
    var fingerprintMismatch = false;
    DartSshTransport? ssh;
    try {
      final pem = await (_makingKey ??= _loadOrCreatePrivateKey().whenComplete(() => _makingKey = null));
      final token = await _vault.read(key: _tokenKey);
      if (generation != _generation) return;
      if (token == null) {
        _setStatus(PhoneLinkStatus.configuration);
        return;
      }
      ssh = await DartSshTransport.connect(
        SshConnectParams(
          host: settings.host,
          port: settings.sshPort,
          username: settings.user,
          auth: SshAuthMethod.privateKey,
          secrets: SshSecrets(privateKey: pem),
          compression: false,
          connectTimeout: const Duration(seconds: 10),
        ),
        (key) => !(fingerprintMismatch = key.fingerprint != settings.fingerprint),
      );
      if (generation != _generation) return;
      _ssh = ssh;
      final forward = await ssh.requestLoopbackForward(settings.remotePort).timeout(const Duration(seconds: 10));
      if (generation != _generation) return;
      _forward = forward.listen(
        (peer) => unawaited(_accept(peer, token, generation)),
        onError: (Object _) => _lost(generation),
        onDone: () => _lost(generation),
      );
      _attempt = 0;
      _touch(generation);
      _schedulePing(ssh, generation);
      _setStatus(PhoneLinkStatus.online);
      await ssh.done;
    } on Object {
      if (generation != _generation) return;
      if (fingerprintMismatch) {
        _closeTransport();
        _setStatus(PhoneLinkStatus.fingerprint);
        return;
      }
    } finally {
      ssh?.close();
    }
    _lost(generation);
  }

  void _lost(int generation) {
    if (generation != _generation || !_unlocked || !config.enabled) return;
    _closeTransport();
    final next = _generation;
    final delay = Duration(seconds: min(60, 1 << min(_attempt++, 6)));
    _setStatus(PhoneLinkStatus.retrying);
    _retry = Timer(delay, () => unawaited(_connect(next)));
  }

  void _schedulePing(DartSshTransport ssh, int generation) {
    if (generation != _generation) return;
    _ping = Timer(const Duration(seconds: 15), () async {
      try {
        await ssh.ping(timeout: const Duration(seconds: 8));
        _schedulePing(ssh, generation);
      } on Object {
        _lost(generation);
      }
    });
  }

  void _touch(int generation) {
    _idle?.cancel();
    _idle = Timer(_idleTime, () {
      if (generation != _generation) return;
      // A long handoff or update download is activity, not idleness.
      if (_busy > 0) return _touch(generation);
      _closeTransport();
      _setStatus(PhoneLinkStatus.idle);
    });
  }

  Future<void> _accept(TunnelChannel peer, String token, int generation) async {
    if (generation != _generation || _peer != null) {
      peer.destroy();
      return;
    }
    _peer = peer;
    final timeout = Timer(_handshakeTime, peer.destroy);
    String? session;
    var pending = 0;
    bool live() => generation == _generation && identical(_peer, peer);

    try {
      await for (final line in phoneLinkFrames(peer.stream)) {
        if (!live()) break;
        if (session == null) {
          session = await openAuthenticatedPhoneLink(line, token, () => _native.invokeMethod<String>('open'));
          if (session == null || !live()) break;
          _session = session;
          timeout.cancel();
          peer.sink.add(utf8.encode(phoneLinkAck));
          continue;
        }
        if (pending >= 32) break;
        final call = isPhoneLinkToolCall(line);
        if (call) {
          _touch(generation);
          _busy++;
        }
        pending++;
        unawaited(
          _dispatch(peer, session, line, live).whenComplete(() {
            pending--;
            if (!call) return;
            _busy--;
            if (generation == _generation) _touch(generation);
          }),
        );
      }
    } on Object {
      // A malformed stream or a platform close has no retryable operations.
    } finally {
      timeout.cancel();
      if (identical(_peer, peer)) {
        _peer = null;
        _session = null;
      }
      if (session != null) unawaited(_closeNative(session));
      peer.destroy();
    }
  }

  Future<void> _dispatch(TunnelChannel peer, String session, String request, bool Function() live) async {
    try {
      final answer = await _native.invokeMapMethod<String, Object?>('line', {'id': session, 'line': request});
      if (!live()) return;
      if (answer == null) {
        peer.destroy();
        return;
      }
      final reply = answer['line'];
      if (reply is! String) return;
      final task = answer['task'];
      if (answer['update'] == true && task is String) {
        await _checkUpdate(peer, session, task, reply, live);
      } else {
        peer.sink.add(utf8.encode('$reply\n'));
      }
    } on Object {
      if (live()) peer.destroy();
    }
  }

  Future<void> _checkUpdate(TunnelChannel peer, String session, String task, String reply, bool Function() live) async {
    final handler = update;
    final requestId = phoneLinkJson(reply)?['id'];
    var summary = 'Update check unavailable.';
    var error = true;
    if (!_checkingUpdate && handler != null && await nativeLive(session, task) && live()) {
      _checkingUpdate = true;
      try {
        await handler(session, task, live);
        summary = 'Signed update check completed on the phone.';
        error = false;
      } on StateError {
        summary = 'The update check or system installer could not complete. See the phone.';
      } finally {
        _checkingUpdate = false;
      }
    }
    if (!live()) return;
    peer.sink.add(
      utf8.encode(
        '${jsonEncode({
          'jsonrpc': '2.0',
          'id': requestId,
          'result': {
            'content': [
              {'type': 'text', 'text': summary},
            ],
            'isError': error,
          },
        })}\n',
      ),
    );
  }

  Future<bool> nativeLive(String session, String task) async =>
      await _native.invokeMethod<bool>('live', {'id': session, 'task': task}) == true;

  Future<void> loadStandingGrant() async => _applyStandingStatus(await _native.invokeMethod<Object?>('standingStatus'));

  Future<void> setStandingGrant(bool enabled) async {
    final accepted = await _native.invokeMethod<bool>(enabled ? 'standingConfirm' : 'standingRevoke');
    await loadStandingGrant();
    if (!enabled && accepted != true) throw StateError('Long-term authorization could not be saved');
  }

  /// Same resume path as the ongoing notification's resume action.
  Future<StandingResumeOutcome> resumeStandingGrant() async {
    final raw = await _native.invokeMethod<Object?>('standingResume');
    bool? paused;
    try {
      await loadStandingGrant();
      paused = standingPaused;
    } on PlatformException catch (error) {
      // The `standingChanged` event refreshes the page later; the reply still says what happened.
      debugPrint('standingStatus reload after resume failed: ${error.code}');
    }
    return resolveStandingResume(raw, paused);
  }

  StandingGrantView get standingView {
    if (standingRevoked) return StandingGrantView.revoked;
    if (standingExpired) return StandingGrantView.expired;
    if (standingNotificationsOff) return StandingGrantView.notificationsOff;
    if (!standingGranted) return StandingGrantView.revoked;
    if (standingPaused) return StandingGrantView.paused;
    return StandingGrantView.active;
  }

  Future<void> showStandingAudit() => _native.invokeMethod<void>('standingAudit');

  Future<void> editLinkDenyList() async {
    await _native.invokeMethod<bool>('editLinkDenyList');
  }

  Future<void> confirmLinkAppScope() async {
    await _native.invokeMethod<bool>('confirmLinkAppScope');
  }

  void _applyStandingStatus(Object? raw) {
    if (_disposed) return;
    final map = raw is Map<Object?, Object?> ? raw : const <Object?, Object?>{};
    // Older native builds send only a bool or only `active` / `noExpiry`.
    final active = raw is Map ? map['active'] == true : raw == true;
    final noExpiry = map['noExpiry'] != false;
    final paused = active && map['paused'] == true;
    final notificationsOff = map['notificationsOff'] == true;
    final revoked = map['revoked'] == true;
    final expired = map['expired'] == true;
    final expiresAt = active ? (map['expiresAt'] as num?)?.toInt() ?? 0 : 0;
    if (standingGranted == active &&
        standingNoExpiry == noExpiry &&
        standingPaused == paused &&
        standingNotificationsOff == notificationsOff &&
        standingRevoked == revoked &&
        standingExpired == expired &&
        standingExpiresAt == expiresAt) {
      return;
    }
    standingGranted = active;
    standingNoExpiry = noExpiry;
    standingPaused = paused;
    standingNotificationsOff = notificationsOff;
    standingRevoked = revoked;
    standingExpired = expired;
    standingExpiresAt = expiresAt;
    notifyListeners();
  }

  Future<void> _closeNative(String session) async {
    try {
      await _native.invokeMethod<void>('close', {'id': session});
    } on Object {
      // Native also revokes on screen-off, expiry and engine detach.
    }
  }

  void _closeTransport() {
    _generation++;
    _retry?.cancel();
    _idle?.cancel();
    _ping?.cancel();
    unawaited(_forward?.cancel());
    _forward = null;
    final session = _session;
    _session = null;
    if (session != null) unawaited(_closeNative(session));
    final peer = _peer;
    _peer = null;
    peer?.destroy();
    _ssh?.close();
    _ssh = null;
  }

  void refreshNotification() {
    if (_disposed || status == PhoneLinkStatus.off || label == null) return;
    unawaited(_native.invokeMethod<void>('status', {'label': label!(status)}).catchError((Object _) {}));
  }

  void _setStatus(PhoneLinkStatus next) {
    if (_disposed) return;
    status = next;
    notifyListeners();
    refreshNotification();
  }

  @override
  void dispose() {
    _disposed = true;
    _closeTransport();
    if (_started) {
      _native.setMethodCallHandler(null);
      unawaited(_native.invokeMethod<void>('disable').catchError((Object _) {}));
    }
    super.dispose();
  }
}
