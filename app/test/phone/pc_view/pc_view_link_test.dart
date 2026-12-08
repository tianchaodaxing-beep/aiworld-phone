// 电脑对话: what a scanned code may carry, which pages the WebView may open,
// and that the loopback listener pipes bytes to the relay and closes itself.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dsh_app/phone/pc_view/pc_view_link.dart';
import 'package:dsh_app/remote/ssh/ssh_transport.dart';
import 'package:flutter_test/flutter_test.dart';

class _Echo implements TunnelChannel {
  _Echo() {
    _in.stream.listen(
      (data) {
        if (!_out.isClosed) _out.add(Uint8List.fromList(data));
      },
      onDone: () {
        if (!_out.isClosed) unawaited(_out.close());
      },
    );
  }

  final _in = StreamController<List<int>>();
  final _out = StreamController<Uint8List>();
  bool destroyed = false;

  @override
  Stream<Uint8List> get stream => _out.stream;

  @override
  StreamSink<List<int>> get sink => _in.sink;

  @override
  void destroy() {
    destroyed = true;
    unawaited(_in.close());
    if (!_out.isClosed) unawaited(_out.close());
  }
}

/// The PC side of a tunnel that closes without a byte: at once when AIWorld
/// is not running on the PC, or [after] a while.
class _Hangup implements TunnelChannel {
  _Hangup([Duration after = Duration.zero]) {
    _in.stream.listen((_) {});
    Timer(after, () {
      if (!_out.isClosed) unawaited(_out.close());
    });
  }

  final _in = StreamController<List<int>>();
  final _out = StreamController<Uint8List>();

  @override
  Stream<Uint8List> get stream => _out.stream;

  @override
  StreamSink<List<int>> get sink => _in.sink;

  @override
  void destroy() {
    unawaited(_in.close());
    if (!_out.isClosed) unawaited(_out.close());
  }
}

class _Relay implements SshTransport {
  _Relay({this.refuse = false});

  /// Nothing listens on the relay port: the PC tunnel is down.
  bool refuse;

  /// The PC side closes every connection without a byte, at once ([Duration.zero])
  /// or after the given time; null: it answers.
  Duration? hangUp;
  final _done = Completer<void>();
  final tunnels = <(String, int)>[];
  bool closed = false;

  /// Pings time out, as after a phone's sleep cut the connection silently.
  bool silent = false;

  @override
  Future<TunnelChannel> openTunnel(String host, int port) async {
    tunnels.add((host, port));
    if (refuse) throw const TunnelRefused();
    final hangUp = this.hangUp;
    if (hangUp != null) return _Hangup(hangUp);
    return _Echo();
  }

  @override
  Future<void> ping({Duration timeout = const Duration(seconds: 10)}) async {
    if (silent) throw TimeoutException('no answer', timeout);
  }

  @override
  Future<void> get done => _done.future;

  @override
  bool get isClosed => closed;

  @override
  void close() {
    closed = true;
    if (!_done.isCompleted) _done.complete();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<String> _roundTrip(int port, String text) async {
  final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
  try {
    socket.add(utf8.encode(text));
    await socket.flush();
    final bytes = await socket.first.timeout(const Duration(seconds: 5));
    return utf8.decode(bytes);
  } finally {
    socket.destroy();
  }
}

class _Memory implements PcViewPortMemory {
  _Memory([this.saved, this.broken = false]);

  int? saved;
  final bool broken;

  @override
  Future<int?> load() async {
    if (broken) throw StateError('preferences unavailable');
    return saved;
  }

  @override
  Future<void> save(int port) async {
    if (broken) throw StateError('preferences unavailable');
    saved = port;
  }
}

class _Silent implements PcViewPortMemory {
  @override
  Future<int?> load() => Completer<int?>().future;

  @override
  Future<void> save(int port) => Completer<void>().future;
}

Future<void> _until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('condition not met in 10 s');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// Waits until nothing accepts connections on [port] any more.
Future<void> _refuses(int port) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (true) {
    try {
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
      socket.destroy();
    } on SocketException {
      return;
    }
    if (DateTime.now().isAfter(deadline)) fail('port $port still accepts connections');
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

void main() {
  group('pcViewPairingToken', () {
    const token = 'aB3-_x.Yz9~QwErTy12345';

    test('reads the pairing URL that the PC shows', () {
      expect(pcViewPairingToken('http://127.0.0.1:3773/pair#token=$token'), token);
      expect(pcViewPairingToken('  http://127.0.0.1:3773/pair#token=$token\n'), token);
    });

    test('reads the same URL inside a t3code app link', () {
      final inner = 'http://127.0.0.1:3773/pair#token=$token';
      expect(pcViewPairingToken('t3code://pair?pairingUrl=${Uri.encodeQueryComponent(inner)}'), token);
    });

    test('refuses anything else', () {
      for (final text in [
        '',
        'hello',
        'http://127.0.0.1:3773/pair',
        'http://127.0.0.1:3773/pair#other=$token',
        'http://127.0.0.1:3773/settings#token=$token',
        'http://127.0.0.1:3773/pair#token=short',
        'ftp://127.0.0.1:3773/pair#token=$token',
        't3code://other?pairingUrl=${Uri.encodeQueryComponent('http://127.0.0.1:3773/pair#token=$token')}',
        't3code://pair',
        'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA aiworld-phone',
      ]) {
        expect(pcViewPairingToken(text), isNull, reason: text);
      }
    });

    test('a pair URI on the phone listener gives the same token back', () {
      const odd = 'a+b/c=d%e&f';
      final uri = pcViewPairUri(3773, odd);
      expect(uri.host, '127.0.0.1');
      expect(uri.port, 3773);
      expect(uri.path, '/pair');
      expect(pcViewPairingToken(uri.toString()), odd);
    });
  });

  group('pcViewIsPairPage', () {
    test('only the pairing page of AIWorld', () {
      expect(pcViewIsPairPage('http://127.0.0.1:40123/pair'), isTrue);
      expect(pcViewIsPairPage('http://127.0.0.1:40123/pair?next=%2F'), isTrue);
      expect(pcViewIsPairPage('http://127.0.0.1:40123/'), isFalse);
      expect(pcViewIsPairPage('http://127.0.0.1:40123/pairing'), isFalse);
      expect(pcViewIsPairPage('http://127.0.0.1:40123/thread/pair'), isFalse);
      expect(pcViewIsPairPage('not a url %'), isFalse);
    });
  });

  group('pcViewAllows', () {
    test('only the phone listener', () {
      expect(pcViewAllows('http://127.0.0.1:3773/', 3773), isTrue);
      expect(pcViewAllows('http://127.0.0.1:3773/pair#token=x', 3773), isTrue);
      expect(pcViewAllows('ws://127.0.0.1:3773/ws', 3773), isTrue);
      for (final url in [
        'http://127.0.0.1:3774/',
        'http://localhost:3773/',
        'https://127.0.0.1:3773/',
        'https://example.com/',
        'http://10.0.0.2:3773/',
        'file:///sdcard/a.html',
        'javascript:alert(1)',
        'intent://scan/#Intent;scheme=zxing;end',
        'not a url',
        'http://user@127.0.0.1:3773/',
        'http://127.0.0.1/',
      ]) {
        expect(pcViewAllows(url, 3773), isFalse, reason: url);
      }
    });

    test('only web pages go to the phone browser', () {
      expect(pcViewOpensOutside('https://example.com/a'), isTrue);
      expect(pcViewOpensOutside('http://example.com/'), isTrue);
      for (final url in ['javascript:alert(1)', 'intent://scan/#Intent;end', 'file:///sdcard/a', 'tel:123', 'https://']) {
        expect(pcViewOpensOutside(url), isFalse, reason: url);
      }
    });
  });

  group('PcViewLink', () {
    test('pipes a phone connection to the relay port where the PC tunnel ends', () async {
      final relay = _Relay();
      final link = PcViewLink(() async => relay);
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.ready);
      expect(link.port, isNotNull);
      expect(await _roundTrip(link.port!, 'GET / HTTP/1.1\r\n\r\n'), 'GET / HTTP/1.1\r\n\r\n');
      expect(relay.tunnels, [('127.0.0.1', pcViewRelayPort)]);
    });

    test('says the PC is unreachable when nothing listens on the relay', () async {
      final link = PcViewLink(() async => _Relay(refuse: true));
      addTearDown(link.dispose);
      await link.start();
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, link.port!);
      await socket.drain<void>().timeout(const Duration(seconds: 5));
      socket.destroy();
      expect(link.status, PcViewStatus.unreachable);
    });

    test('checks an unreachable PC again on its own and reads ready once it answers', () async {
      final relay = _Relay(refuse: true);
      final link = PcViewLink(() async => relay, answerWait: const Duration(milliseconds: 200));
      addTearDown(link.dispose);
      await link.start();
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, link.port!);
      await socket.drain<void>().timeout(const Duration(seconds: 5));
      socket.destroy();
      expect(link.status, PcViewStatus.unreachable);
      final asked = relay.tunnels.length;
      // Still down at the next check: it stays unreachable and keeps checking.
      await _until(() => relay.tunnels.length > asked);
      expect(link.status, PcViewStatus.unreachable);
      // The PC comes back: no page load needed for the status to clear.
      relay.refuse = false;
      await _until(() => link.status == PcViewStatus.ready);
      expect(relay.closed, isFalse);
      expect(relay.tunnels.every((t) => t == ('127.0.0.1', pcViewRelayPort)), isTrue);
    });

    test('a PC side that hangs up without a byte (AIWorld not running) reads unreachable until it answers', () async {
      final relay = _Relay()..hangUp = Duration.zero;
      final link = PcViewLink(() async => relay, answerWait: const Duration(milliseconds: 500));
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.ready);
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, link.port!);
      socket.add(utf8.encode('GET / HTTP/1.1\r\n\r\n'));
      // The page's request ends with nothing: the WebView's load fails.
      expect(await socket.fold<int>(0, (n, bytes) => n + bytes.length).timeout(const Duration(seconds: 5)), 0);
      socket.destroy();
      await _until(() => link.status == PcViewStatus.unreachable);
      // Still down at the next check: a fresh channel closes at once again.
      final asked = relay.tunnels.length;
      await _until(() => relay.tunnels.length > asked);
      expect(link.status, PcViewStatus.unreachable);
      // AIWorld runs again: a fresh channel stays open, with nothing sent.
      relay.hangUp = null;
      await _until(() => link.status == PcViewStatus.ready);
    });

    test('a connection the PC side closes late without a byte is not taken for a PC that is down', () async {
      final relay = _Relay()..hangUp = const Duration(milliseconds: 600);
      final link = PcViewLink(() async => relay, answerWait: const Duration(milliseconds: 200));
      addTearDown(link.dispose);
      await link.start();
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, link.port!);
      await socket.drain<void>().timeout(const Duration(seconds: 5));
      socket.destroy();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(link.status, PcViewStatus.ready);
    });

    test('stop ends the checks on an unreachable PC', () async {
      final relay = _Relay(refuse: true);
      final link = PcViewLink(() async => relay);
      addTearDown(link.dispose);
      await link.start();
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, link.port!);
      await socket.drain<void>().timeout(const Duration(seconds: 5));
      socket.destroy();
      expect(link.status, PcViewStatus.unreachable);
      await link.stop();
      final asked = relay.tunnels.length;
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(relay.tunnels.length, asked);
      expect(link.status, PcViewStatus.off);
    });

    test('closes the listener after the idle time', () async {
      final relay = _Relay();
      final link = PcViewLink(() async => relay, idleTime: const Duration(milliseconds: 300));
      addTearDown(link.dispose);
      await link.start();
      final port = link.port!;
      await _until(() => link.status == PcViewStatus.idle);
      expect(link.open, isFalse);
      expect(relay.closed, isTrue);
      await _refuses(port);
    });

    test('stop closes the listener and the relay login', () async {
      final relay = _Relay();
      final link = PcViewLink(() async => relay);
      addTearDown(link.dispose);
      await link.start();
      final port = link.port!;
      await link.stop();
      expect(link.status, PcViewStatus.off);
      expect(relay.closed, isTrue);
      await expectLater(Socket.connect(InternetAddress.loopbackIPv4, port), throwsA(isA<SocketException>()));
    });

    test('asks for the relay settings when the phone link has none', () async {
      final link = PcViewLink(() async => throw const PcViewNotConfigured());
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.configuration);
      expect(link.open, isFalse);
    });

    test('stops on a changed relay fingerprint', () async {
      final link = PcViewLink(() async => throw const PcViewFingerprintMismatch());
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.fingerprint);
      // Closed, so the page's next request cannot start another handshake.
      expect(link.open, isFalse);
    });

    test('reconnects after the relay drops', () async {
      final relays = <_Relay>[];
      final link = PcViewLink(() async => relays.last);
      addTearDown(link.dispose);
      relays.add(_Relay());
      await link.start();
      expect(link.status, PcViewStatus.ready);
      relays.add(_Relay());
      relays.first.close();
      await _until(() => link.status == PcViewStatus.retrying);
      await _until(() => link.status == PcViewStatus.ready);
      expect(await _roundTrip(link.port!, 'again'), 'again');
      expect(relays.last.tunnels, isNotEmpty);
    });

    test('a failed relay login retries instead of giving up', () async {
      var calls = 0;
      final relay = _Relay();
      final link = PcViewLink(() async {
        calls++;
        if (calls == 1) throw const SocketException('relay down');
        return relay;
      });
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.retrying);
      await _until(() => link.status == PcViewStatus.ready);
      expect(calls, 2);
    });

    test('takes a random port, not the PC server port', () async {
      final link = PcViewLink(() async => _Relay());
      addTearDown(link.dispose);
      await link.start();
      expect(link.port, isNot(anyOf(isNull, 0, 3773)));
    });

    test('opens on the remembered port again, so the page keeps its origin', () async {
      final memory = _Memory();
      final first = PcViewLink(() async => _Relay(), portMemory: memory);
      await first.start();
      final port = first.port!;
      await _until(() => memory.saved == port);
      await first.stop();
      first.dispose();
      final second = PcViewLink(() async => _Relay(), portMemory: memory);
      addTearDown(second.dispose);
      await second.start();
      expect(second.port, port);
      expect(second.status, PcViewStatus.ready);
    });

    test('takes another port when the remembered one is busy, and remembers that one', () async {
      final busy = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(busy.close);
      final memory = _Memory(busy.port);
      final link = PcViewLink(() async => _Relay(), portMemory: memory);
      addTearDown(link.dispose);
      await link.start();
      expect(link.port, isNot(anyOf(isNull, busy.port, 3773)));
      await _until(() => memory.saved == link.port);
    });

    test('never asks for a privileged port or the PC server port', () async {
      expect(pcViewPortUsable(null), isFalse);
      expect(pcViewPortUsable(80), isFalse);
      expect(pcViewPortUsable(3773), isFalse);
      expect(pcViewPortUsable(70000), isFalse);
      expect(pcViewPortUsable(45678), isTrue);
      final link = PcViewLink(() async => _Relay(), portMemory: _Memory(3773));
      addTearDown(link.dispose);
      await link.start();
      expect(link.port, isNot(anyOf(isNull, 3773)));
    });

    test('a quick reopen waits for the old listener and keeps the port', () async {
      final memory = _Memory();
      final link = PcViewLink(() async => _Relay(), portMemory: memory);
      addTearDown(link.dispose);
      await link.start();
      final port = link.port!;
      await _until(() => memory.saved == port);
      unawaited(link.stop());
      await link.start();
      expect(link.port, port);
    });

    test('a memory that never answers does not hold the page', () async {
      final link = PcViewLink(() async => _Relay(), portMemory: _Silent());
      addTearDown(link.dispose);
      await link.start();
      expect(link.open, isTrue);
      expect(link.status, PcViewStatus.ready);
    });

    test('a broken memory still opens the page on a random port', () async {
      final link = PcViewLink(() async => _Relay(), portMemory: _Memory(null, true));
      addTearDown(link.dispose);
      await link.start();
      expect(link.open, isTrue);
      expect(link.status, PcViewStatus.ready);
    });

    test('stays open without touches when no idle time is set', () async {
      final link = PcViewLink(() async => _Relay());
      addTearDown(link.dispose);
      expect(link.idleTime, isNull);
      await link.start();
      link.touch();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(link.open, isTrue);
      expect(link.status, PcViewStatus.ready);
    });

    test('resume opens a closed link', () async {
      final link = PcViewLink(() async => _Relay());
      addTearDown(link.dispose);
      await link.resume();
      expect(link.open, isTrue);
      expect(link.status, PcViewStatus.ready);
    });

    test('resume replaces a relay login that no longer answers, on the same port', () async {
      final relays = <_Relay>[];
      final link = PcViewLink(() async => relays.last, pingEvery: const Duration(minutes: 5));
      addTearDown(link.dispose);
      relays.add(_Relay());
      await link.start();
      final port = link.port!;
      relays.first.silent = true;
      relays.add(_Relay());
      await link.resume();
      expect(relays.first.closed, isTrue);
      expect(link.status, PcViewStatus.ready);
      // The same listener, so the page keeps its origin and is not loaded again.
      expect(link.port, port);
      expect(await _roundTrip(port, 'back'), 'back');
      expect(relays.last.tunnels, isNotEmpty);
    });

    test('resume logs in at once instead of waiting out the backoff', () async {
      var calls = 0;
      final relays = <_Relay>[];
      final link = PcViewLink(() async {
        calls++;
        if (calls == 2) throw const SocketException('relay down');
        final relay = _Relay();
        relays.add(relay);
        return relay;
      });
      addTearDown(link.dispose);
      await link.start();
      expect(calls, 1);
      // The login drops and the first retry fails, so the next one waits 2 s.
      relays.first.close();
      await _until(() => calls == 2);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(link.status, PcViewStatus.retrying);
      final clock = Stopwatch()..start();
      await link.resume();
      expect(calls, 3);
      expect(link.status, PcViewStatus.ready);
      expect(clock.elapsed, lessThan(const Duration(milliseconds: 1500)));
    });

    test('traffic alone does not keep the link open; touches do', () async {
      final relay = _Relay();
      // Wide margins: one slow tick on a busy runner must not close the link.
      final link = PcViewLink(() async => relay, idleTime: const Duration(seconds: 3));
      addTearDown(link.dispose);
      await link.start();
      for (var i = 0; i < 8; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        link.touch();
      }
      expect(link.open, isTrue);
      final port = link.port!;
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
      addTearDown(socket.destroy);
      unawaited(socket.done.then<void>((_) {}, onError: (Object _) {}));
      var echoed = 0;
      final echoes = socket.listen((_) => echoed++, onError: (Object _) {}, cancelOnError: true);
      addTearDown(echoes.cancel);
      final talking = Timer.periodic(const Duration(milliseconds: 50), (_) => socket.add(utf8.encode('ping')));
      addTearDown(talking.cancel);
      await _until(() => link.status == PcViewStatus.idle);
      talking.cancel();
      expect(echoed, greaterThan(0));
      expect(link.open, isFalse);
    });

    test('a refused key stops without retrying', () async {
      var calls = 0;
      final link = PcViewLink(() async {
        calls++;
        throw const PcViewLoginRefused();
      });
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.refused);
      // The listener is closed, so no page request can start another login.
      expect(link.open, isFalse);
      expect(link.port, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(calls, 1);
      expect(link.status, PcViewStatus.refused);
      // 重新连接 tries once more.
      await link.start();
      expect(calls, 2);
    });

    test('a stop just before a start leaves the new link alone', () async {
      final link = PcViewLink(() async => _Relay());
      addTearDown(link.dispose);
      await link.start();
      unawaited(link.stop());
      await link.start();
      expect(link.status, PcViewStatus.ready);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(link.status, PcViewStatus.ready);
      expect(link.open, isTrue);
      expect(await _roundTrip(link.port!, 'kept'), 'kept');
    });

    test('a start after a stop during the bind opens a listener', () async {
      final link = PcViewLink(() async => _Relay());
      addTearDown(link.dispose);
      final first = link.start();
      unawaited(link.stop());
      await link.start();
      await first;
      expect(link.open, isTrue);
      expect(link.status, PcViewStatus.ready);
      expect(await _roundTrip(link.port!, 'open'), 'open');
    });

    test('connections during one failed login count as one attempt', () async {
      var calls = 0;
      final first = Completer<SshTransport>();
      final relay = _Relay();
      final link = PcViewLink(() {
        calls++;
        return calls == 1 ? first.future : Future.value(relay);
      });
      addTearDown(link.dispose);
      unawaited(link.start());
      await _until(() => link.port != null);
      final sockets = [for (var i = 0; i < 5; i++) await Socket.connect(InternetAddress.loopbackIPv4, link.port!)];
      addTearDown(() {
        for (final socket in sockets) {
          socket.destroy();
        }
      });
      await Future<void>.delayed(const Duration(milliseconds: 100));
      first.completeError(const SocketException('relay down'));
      await _until(() => link.status == PcViewStatus.retrying);
      expect(calls, 1);
      // One failure waits 1 s; five counted failures would wait 32 s.
      await _until(() => link.status == PcViewStatus.ready);
      expect(calls, 2);
    });

    test('a login from before stop never closes the new one', () async {
      final old = Completer<SshTransport>();
      final oldRelay = _Relay();
      final newRelay = _Relay();
      var calls = 0;
      final link = PcViewLink(() {
        calls++;
        return calls == 1 ? old.future : Future.value(newRelay);
      });
      addTearDown(link.dispose);
      unawaited(link.start());
      await _until(() => calls == 1);
      await link.stop();
      await link.start();
      expect(link.status, PcViewStatus.ready);
      old.complete(oldRelay);
      await _until(() => oldRelay.closed);
      expect(newRelay.closed, isFalse);
      expect(link.status, PcViewStatus.ready);
      expect(await _roundTrip(link.port!, 'still'), 'still');
    });
  });

  test('the PC view code logs nothing, so no pairing token or page address reaches a log', () {
    final call = RegExp(r'\b(print|debugPrint|log|logInfo|logWarning|logError)\s*\(|dart:developer|Logger\b');
    for (final path in ['lib/phone/pc_view/pc_view_link.dart', 'lib/ui/phone/pc_view_page.dart']) {
      final hits = File(path).readAsLinesSync().where((line) => !line.trimLeft().startsWith('//') && call.hasMatch(line));
      expect(hits, isEmpty, reason: path);
    }
  });
}
