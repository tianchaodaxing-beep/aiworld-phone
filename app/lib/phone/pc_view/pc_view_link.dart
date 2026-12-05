// 电脑对话: the PC's AIWorld web page on this phone, through the Hong Kong relay.
//
// One SSH login with the phone link's own key and host fingerprint, and a
// loopback listener on this phone that pipes each connection to the relay's
// 127.0.0.1:22411. The PC keeps a reverse tunnel from there to its AIWorld
// server (127.0.0.1:3773), so neither the PC nor the phone opens a port to any
// network. pandao chose this route on 2026-12-06 (Q-20261206-027, A).
//
// The listener takes 127.0.0.1:3773 when it is free, so the page's origin and
// its session cookie name match the PC's own. Any app on the phone can reach a
// loopback port; the AIWorld server still asks every request for the session
// cookie that only this app's WebView holds. The listener lives only while the
// page is shown, and closes after [PcViewLink.idleTime] without traffic.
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

/// The PC's AIWorld port; the phone listens on the same number when it can.
const pcViewPreferredPort = 3773;

enum PcViewStatus { off, connecting, ready, unreachable, retrying, idle, configuration, fingerprint }

/// Opens one authenticated SSH connection to the relay. Throws
/// [PcViewFingerprintMismatch] when the relay's host key is not the saved one,
/// and [PcViewNotConfigured] when the phone link has no complete relay settings.
typedef PcViewConnect = Future<SshTransport> Function();

class PcViewNotConfigured implements Exception {
  const PcViewNotConfigured();
}

class PcViewFingerprintMismatch implements Exception {
  const PcViewFingerprintMismatch();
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

/// Only the phone's own listener: no other host, port or scheme.
bool pcViewAllows(String url, int port) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return (uri.scheme == 'http' || uri.scheme == 'ws') && uri.host == '127.0.0.1' && uri.port == port;
}

class PcViewLink extends ChangeNotifier {
  PcViewLink(
    this._connect, {
    this.relayPort = pcViewRelayPort,
    this.preferredPort = pcViewPreferredPort,
    this.idleTime = const Duration(minutes: 10),
    this.pingEvery = const Duration(seconds: 20),
  });

  final PcViewConnect _connect;
  final int relayPort;

  /// 0 picks any free port (tests).
  final int preferredPort;
  final Duration idleTime;
  final Duration pingEvery;

  PcViewStatus status = PcViewStatus.off;

  /// The listener's port while open; the page URL depends on it.
  int? port;

  int _generation = 0;
  int _attempt = 0;
  bool _disposed = false;
  ServerSocket? _server;
  SshTransport? _ssh;
  Future<SshTransport>? _connecting;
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
      final generation = ++_generation;
      final ServerSocket server;
      try {
        server = await _bind();
      } on SocketException {
        _setStatus(PcViewStatus.configuration);
        return;
      }
      if (generation != _generation || _disposed) {
        await server.close();
        return;
      }
      _server = server;
      port = server.port;
      _accepting = server.listen((socket) => unawaited(_serve(socket, _generation)));
    }
    _touch(_generation);
    await _login(_generation);
  }

  Future<ServerSocket> _bind() async {
    try {
      return await ServerSocket.bind(InternetAddress.loopbackIPv4, preferredPort);
    } on SocketException {
      if (preferredPort == 0) rethrow;
      return ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    }
  }

  Future<SshTransport?> _login(int generation) async {
    if (_ssh case final ssh? when !ssh.isClosed) return ssh;
    _setStatus(_attempt == 0 ? PcViewStatus.connecting : PcViewStatus.retrying);
    final SshTransport ssh;
    try {
      ssh = await (_connecting ??= _connect().whenComplete(() => _connecting = null));
    } on PcViewNotConfigured {
      if (generation == _generation) _setStatus(PcViewStatus.configuration);
      return null;
    } on PcViewFingerprintMismatch {
      if (generation == _generation) _setStatus(PcViewStatus.fingerprint);
      return null;
    } on Object {
      _lost(generation);
      return null;
    }
    // Several sockets can wait on the same login; only the first takes it over.
    if (identical(_ssh, ssh)) return ssh;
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
        _lost(generation);
      }
    });
  }

  Future<void> _serve(Socket socket, int generation) async {
    _touch(generation);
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
      _lost(generation);
      return;
    }
    if (generation != _generation || _disposed) {
      channel.destroy();
      socket.destroy();
      return;
    }
    if (status == PcViewStatus.unreachable) _setStatus(PcViewStatus.ready);
    final pipe = _Pipe(socket, channel, () => _touch(generation));
    _pipes.add(pipe);
    await pipe.done;
    _pipes.remove(pipe);
  }

  void _touch(int generation) {
    _idle?.cancel();
    _idle = Timer(idleTime, () {
      if (generation != _generation) return;
      unawaited(stop(PcViewStatus.idle));
    });
  }

  /// Closes the listener, every open pipe and the relay login.
  Future<void> stop([PcViewStatus next = PcViewStatus.off]) async {
    _generation++;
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
    await _closeServer();
    _setStatus(next);
  }

  Future<void> _closeServer() async {
    final server = _server;
    _server = null;
    port = null;
    await _accepting?.cancel();
    _accepting = null;
    await server?.close();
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
/// control from addStream. Either side ending ends both.
class _Pipe {
  _Pipe(this._socket, this._channel, void Function() activity) {
    final up = _channel.sink
        .addStream(_socket.map((data) {
          activity();
          return data;
        }))
        .then((_) => _channel.sink.close());
    final down = _socket
        .addStream(_channel.stream.map((data) {
          activity();
          return data;
        }))
        .then((_) => _socket.close());
    done = Future.wait([up, down]).then<void>((_) {}, onError: (Object _) => close()).whenComplete(close);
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
