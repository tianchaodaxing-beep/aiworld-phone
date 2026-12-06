// 电脑对话: the PC's AIWorld web page on this phone, through the Hong Kong relay.
//
// One SSH login with the phone link's own key and host fingerprint, and a
// loopback listener on this phone that pipes each connection to the relay's
// 127.0.0.1:22411. The PC keeps a reverse tunnel from there to its AIWorld
// server (127.0.0.1:3773), so neither the PC nor the phone opens a port to any
// network. The owner chose this route on 2026-12-06.
//
// The listener first asks for the port it had last time ([PcViewPortMemory]),
// and takes a random loopback port when that one is busy or unknown. The page's
// origin includes the port, so keeping it lets the WebView reuse its cache and
// what the page stored (a dismissed notice, for one); with a new port each time
// the page loaded everything again and showed the same notices on every
// reconnect (owner, 2026-12-06: 「特别卡顿且UI不兼容」). Another app that takes
// the remembered port first gets nothing: the bind fails, a random port is used,
// and the WebView only ever loads the port this listener holds. Any app on the
// phone can still reach the open port; the AIWorld server asks every request
// for the session cookie that only this app's WebView holds, and turns away
// requests from any other origin. The listener lives while the page is open:
// it does not close for lack of touches unless [PcViewLink.idleTime] is set,
// because the owner read the 10-minute close as a lost pairing and asked for a
// link that stays up (2026-12-06 22:02:30). The page drops its WebView whenever
// the listener closes, so nothing keeps sending the cookie to a port that is no
// longer ours. [PcViewLink.resume] checks the relay login at once when the app
// comes back to the front, rather than after the next ping or backoff.
//
// Nothing here reads, logs or keeps a pairing token: the page hands the token
// straight to the WebView, and AIWorld's own pairing page trades it for a
// session cookie.

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../remote/ssh/ssh_transport.dart';

/// The relay's loopback port where the PC's reverse tunnel ends.
const pcViewRelayPort = 22411;

enum PcViewStatus { off, connecting, ready, unreachable, retrying, idle, configuration, fingerprint, refused }

/// Opens one authenticated SSH connection to the relay. Throws
/// [PcViewFingerprintMismatch] when the relay's host key is not the saved one,
/// [PcViewLoginRefused] when the relay turns the phone's key away, and
/// [PcViewNotConfigured] when the phone link has no complete relay settings.
typedef PcViewConnect = Future<SshTransport> Function();

class PcViewNotConfigured implements Exception {
  const PcViewNotConfigured();
}

class PcViewFingerprintMismatch implements Exception {
  const PcViewFingerprintMismatch();
}

class PcViewLoginRefused implements Exception {
  const PcViewLoginRefused();
}

/// The pairing token in what the PC's 「手机配对」 window shows: the pairing URL
/// (`http://127.0.0.1:3773/pair#token=…`), or that URL wrapped in
/// `t3code://pair?pairingUrl=…`. Anything else is null.
String? pcViewPairingToken(String scanned) {
  var uri = Uri.tryParse(scanned.trim());
  if (uri == null) return null;
  if (uri.scheme == 't3code') {
    if (uri.host != 'pair') return null;
    final inner = uri.queryParameters['pairingUrl'];
    uri = inner == null ? null : Uri.tryParse(inner);
    if (uri == null) return null;
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (uri.path != '/pair' || uri.fragment.isEmpty) return null;
  final String? token;
  try {
    token = Uri.splitQueryString(uri.fragment)['token'];
  } on FormatException {
    return null;
  }
  if (token == null || !RegExp(r'^[\x21-\x7e]{8,1024}$').hasMatch(token)) return null;
  return token;
}

/// AIWorld's own pairing page on the phone's listener, with [token].
Uri pcViewPairUri(int port, String token) => Uri(
  scheme: 'http',
  host: '127.0.0.1',
  port: port,
  path: '/pair',
  fragment: 'token=${Uri.encodeQueryComponent(token)}',
);

/// The page's start, on the phone's listener.
Uri pcViewHomeUri(int port) => Uri(scheme: 'http', host: '127.0.0.1', port: port, path: '/');

/// Only the phone's own listener: no other host, port, scheme or user info.
bool pcViewAllows(String url, int port) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return (uri.scheme == 'http' || uri.scheme == 'ws') &&
      uri.host == '127.0.0.1' &&
      uri.userInfo.isEmpty &&
      uri.hasPort &&
      uri.port == port;
}

/// A link the page may hand to the phone's browser: web pages only.
bool pcViewOpensOutside(String url) {
  final uri = Uri.tryParse(url);
  return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty;
}

/// Keeps the listener's port between openings, so the page keeps one origin.
abstract interface class PcViewPortMemory {
  /// The port of the last opening, or null.
  Future<int?> load();

  Future<void> save(int port);
}

/// A remembered port the listener may ask for: unprivileged, and never the PC
/// server's own port, which the page would otherwise share an origin with.
bool pcViewPortUsable(int? port) => port != null && port >= 1024 && port <= 65535 && port != 3773;

class PcViewLink extends ChangeNotifier {
  PcViewLink(
    this._connect, {
    this.relayPort = pcViewRelayPort,
    this.idleTime,
    this.pingEvery = const Duration(seconds: 20),
    this.portMemory,
  });

  final PcViewConnect _connect;
  final PcViewPortMemory? portMemory;
  final int relayPort;
  /// Closes the listener after this long without a touch; null: never.
  final Duration? idleTime;
  final Duration pingEvery;

  PcViewStatus status = PcViewStatus.off;

  /// The listener's port while open; the page URL depends on it.
  int? port;

  int _generation = 0;
  int _attempt = 0;
  bool _disposed = false;
  ServerSocket? _server;
  Future<ServerSocket?>? _binding;

  /// The last listener's close, which a new bind waits for.
  Future<void>? _closing;
  SshTransport? _ssh;
  Future<SshTransport?>? _connecting;
  StreamSubscription<Socket>? _accepting;
  Timer? _idle;
  Timer? _retry;
  Timer? _ping;
  final _pipes = <_Pipe>{};

  bool get open => _server != null;

  /// Opens the listener and the relay login. Safe to call again while open.
  Future<void> start() async {
    if (_disposed) return;
    if (_server == null) {
      final binding = _binding ??= _bind();
      await binding;
      if (identical(_binding, binding)) _binding = null;
      // A stop() during the bind closed it again.
      if (_server == null) return;
    }
    touch();
    await _login(_generation);
  }

  Future<ServerSocket?> _bind() async {
    final generation = ++_generation;
    // The last listener may still be closing on the remembered port.
    await _closing;
    int? remembered;
    try {
      remembered = await portMemory?.load().timeout(const Duration(seconds: 2));
    } on Object {
      remembered = null;
    }
    ServerSocket? server;
    if (pcViewPortUsable(remembered)) {
      try {
        server = await ServerSocket.bind(InternetAddress.loopbackIPv4, remembered!);
      } on SocketException {
        server = null;
      }
    }
    try {
      server ??= await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    } on SocketException {
      _setStatus(PcViewStatus.configuration);
      return null;
    }
    if (generation != _generation || _disposed) {
      await server.close();
      return null;
    }
    _server = server;
    port = server.port;
    if (server.port != remembered) unawaited(_remember(server.port));
    _accepting = server.listen((socket) => unawaited(_serve(socket, generation)));
    return server;
  }

  /// Saves [port] for the next opening; a store that fails only costs the cache.
  Future<void> _remember(int port) async {
    try {
      await portMemory?.save(port);
    } on Object {
      // The page works on any port.
    }
  }

  /// A touch on the page: keeps the listener open for another [idleTime].
  void touch() {
    final idleTime = this.idleTime;
    if (_server == null || idleTime == null) return;
    final generation = _generation;
    _idle?.cancel();
    _idle = Timer(idleTime, () {
      if (generation == _generation) unawaited(stop(PcViewStatus.idle));
    });
  }

  /// The app is back in front: a login that waits for its retry starts now,
  /// and a login that may have died while the phone slept is checked now, so
  /// the page's own reconnect finds the link up. Opens the link when closed.
  Future<void> resume() async {
    if (_disposed) return;
    if (_server == null) return start();
    final generation = _generation;
    final ssh = _ssh;
    if (ssh != null && !ssh.isClosed) {
      try {
        await ssh.ping(timeout: const Duration(seconds: 5));
        return;
      } on Object {
        if (!identical(_ssh, ssh) || generation != _generation) return;
        _lost(generation);
      }
    }
    if (generation != _generation || _server == null) return;
    // Only a pending retry is cut short; a stop for a reason trying again
    // cannot change (fingerprint, refused key) has closed the listener.
    _retry?.cancel();
    await _login(generation);
  }

  /// The relay login for [generation]; every caller of one generation shares
  /// one attempt, and only that attempt reacts to its failure.
  Future<SshTransport?> _login(int generation) {
    if (_ssh case final ssh? when !ssh.isClosed) return Future.value(ssh);
    // While a retry waits, connections are turned away rather than each
    // starting a login of its own; the retry timer makes the next attempt.
    if (generation != _generation || (_retry?.isActive ?? false)) return Future.value();
    final pending = _connecting;
    if (pending != null) return pending;
    final attempt = _establish(generation);
    _connecting = attempt;
    unawaited(attempt.whenComplete(() {
      if (identical(_connecting, attempt)) _connecting = null;
    }));
    return attempt;
  }

  Future<SshTransport?> _establish(int generation) async {
    _setStatus(_attempt == 0 ? PcViewStatus.connecting : PcViewStatus.retrying);
    final SshTransport ssh;
    try {
      ssh = await _connect();
    } on PcViewNotConfigured {
      _halt(generation, PcViewStatus.configuration);
      return null;
    } on PcViewFingerprintMismatch {
      _halt(generation, PcViewStatus.fingerprint);
      return null;
    } on PcViewLoginRefused {
      _halt(generation, PcViewStatus.refused);
      return null;
    } on Object {
      _lost(generation);
      return null;
    }
    if (generation != _generation || _disposed || _server == null) {
      ssh.close();
      return null;
    }
    _ssh = ssh;
    _attempt = 0;
    _setStatus(PcViewStatus.ready);
    _schedulePing(ssh, generation);
    unawaited(ssh.done.then((_) {
      if (identical(_ssh, ssh)) _lost(generation);
    }));
    return ssh;
  }

  /// A result that trying again cannot change: close the listener, so the
  /// page's next request does not start another login; 重新连接 starts over.
  void _halt(int generation, PcViewStatus status) {
    if (generation == _generation) unawaited(stop(status));
  }

  void _lost(int generation) {
    if (generation != _generation || _disposed || _server == null) return;
    _ping?.cancel();
    _ssh?.close();
    _ssh = null;
    final delay = Duration(seconds: min(60, 1 << min(_attempt++, 6)));
    _setStatus(PcViewStatus.retrying);
    _retry?.cancel();
    _retry = Timer(delay, () => unawaited(_login(generation)));
  }

  void _schedulePing(SshTransport ssh, int generation) {
    _ping?.cancel();
    _ping = Timer(pingEvery, () async {
      if (generation != _generation || !identical(_ssh, ssh)) return;
      try {
        await ssh.ping(timeout: const Duration(seconds: 8));
        _schedulePing(ssh, generation);
      } on Object {
        if (identical(_ssh, ssh)) _lost(generation);
      }
    });
  }

  Future<void> _serve(Socket socket, int generation) async {
    final ssh = await _login(generation);
    if (ssh == null || generation != _generation) {
      socket.destroy();
      return;
    }
    final TunnelChannel channel;
    try {
      channel = await ssh.openTunnel('127.0.0.1', relayPort).timeout(const Duration(seconds: 10));
    } on TunnelRefused {
      // The relay is up but nothing listens there: the PC's tunnel is down.
      socket.destroy();
      if (generation == _generation) _setStatus(PcViewStatus.unreachable);
      return;
    } on Object {
      socket.destroy();
      if (identical(_ssh, ssh)) _lost(generation);
      return;
    }
    if (generation != _generation || _disposed) {
      channel.destroy();
      socket.destroy();
      return;
    }
    if (status == PcViewStatus.unreachable) _setStatus(PcViewStatus.ready);
    final pipe = _Pipe(socket, channel);
    _pipes.add(pipe);
    await pipe.done;
    _pipes.remove(pipe);
  }

  /// Closes the listener, every open pipe and the relay login. Everything but
  /// the socket close happens at once, so a start() right after it, even
  /// before the returned future completes, opens a fresh listener and keeps
  /// its own status.
  Future<void> stop([PcViewStatus next = PcViewStatus.off]) {
    _generation++;
    _binding = null;
    _connecting = null;
    _idle?.cancel();
    _retry?.cancel();
    _ping?.cancel();
    for (final pipe in [..._pipes]) {
      pipe.close();
    }
    _pipes.clear();
    _ssh?.close();
    _ssh = null;
    _attempt = 0;
    final server = _server;
    final accepting = _accepting;
    _server = null;
    _accepting = null;
    port = null;
    _setStatus(next);
    return _closing = _close(accepting, server);
  }

  Future<void> _close(StreamSubscription<Socket>? accepting, ServerSocket? server) async {
    try {
      await accepting?.cancel();
      await server?.close();
    } on Object {
      // Best effort: the next opening takes another port if this one stays busy.
    }
  }

  void _setStatus(PcViewStatus next) {
    if (_disposed || status == next) return;
    status = next;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(stop());
    _disposed = true;
    super.dispose();
  }
}

/// Bytes both ways between a phone socket and a relay channel, with flow
/// control from addStream. Either side ending or failing ends both.
class _Pipe {
  _Pipe(this._socket, this._channel) {
    final up = _channel.sink.addStream(_socket).then((_) => _channel.sink.close());
    final down = _socket.addStream(_channel.stream).then((_) => _socket.close());
    done = Future.wait([up, down], eagerError: true).then<void>((_) {}, onError: (Object _) {}).whenComplete(close);
  }

  final Socket _socket;
  final TunnelChannel _channel;
  late final Future<void> done;
  bool _closed = false;

  void close() {
    if (_closed) return;
    _closed = true;
    _socket.destroy();
    _channel.destroy();
  }
}
