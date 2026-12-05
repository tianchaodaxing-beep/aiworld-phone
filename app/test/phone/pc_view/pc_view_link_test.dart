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

class _Relay implements SshTransport {
  _Relay({this.refuse = false});

  final bool refuse;
  final _done = Completer<void>();
  final tunnels = <(String, int)>[];
  bool closed = false;

  @override
  Future<TunnelChannel> openTunnel(String host, int port) async {
    tunnels.add((host, port));
    if (refuse) throw const TunnelRefused();
    return _Echo();
  }

  @override
  Future<void> ping({Duration timeout = const Duration(seconds: 10)}) async {}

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

Future<void> _until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('condition not met in 5 s');
    await Future<void>.delayed(const Duration(milliseconds: 20));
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
      ]) {
        expect(pcViewAllows(url, 3773), isFalse, reason: url);
      }
    });
  });

  group('PcViewLink', () {
    test('pipes a phone connection to the relay port where the PC tunnel ends', () async {
      final relay = _Relay();
      final link = PcViewLink(() async => relay, preferredPort: 0);
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.ready);
      expect(link.port, isNotNull);
      expect(await _roundTrip(link.port!, 'GET / HTTP/1.1\r\n\r\n'), 'GET / HTTP/1.1\r\n\r\n');
      expect(relay.tunnels, [('127.0.0.1', pcViewRelayPort)]);
    });

    test('says the PC is unreachable when nothing listens on the relay', () async {
      final link = PcViewLink(() async => _Relay(refuse: true), preferredPort: 0);
      addTearDown(link.dispose);
      await link.start();
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, link.port!);
      await socket.drain<void>().timeout(const Duration(seconds: 5));
      socket.destroy();
      expect(link.status, PcViewStatus.unreachable);
    });

    test('closes the listener after the idle time', () async {
      final relay = _Relay();
      final link = PcViewLink(() async => relay, preferredPort: 0, idleTime: const Duration(milliseconds: 300));
      addTearDown(link.dispose);
      await link.start();
      final port = link.port!;
      await _until(() => link.status == PcViewStatus.idle);
      expect(link.open, isFalse);
      expect(relay.closed, isTrue);
      await expectLater(Socket.connect(InternetAddress.loopbackIPv4, port), throwsA(isA<SocketException>()));
    });

    test('stop closes the listener and the relay login', () async {
      final relay = _Relay();
      final link = PcViewLink(() async => relay, preferredPort: 0);
      addTearDown(link.dispose);
      await link.start();
      final port = link.port!;
      await link.stop();
      expect(link.status, PcViewStatus.off);
      expect(relay.closed, isTrue);
      await expectLater(Socket.connect(InternetAddress.loopbackIPv4, port), throwsA(isA<SocketException>()));
    });

    test('asks for the relay settings when the phone link has none', () async {
      final link = PcViewLink(() async => throw const PcViewNotConfigured(), preferredPort: 0);
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.configuration);
    });

    test('stops on a changed relay fingerprint', () async {
      final link = PcViewLink(() async => throw const PcViewFingerprintMismatch(), preferredPort: 0);
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.fingerprint);
    });

    test('reconnects after the relay drops', () async {
      final relays = <_Relay>[];
      final link = PcViewLink(() async => relays.last, preferredPort: 0);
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
      }, preferredPort: 0);
      addTearDown(link.dispose);
      await link.start();
      expect(link.status, PcViewStatus.retrying);
      await _until(() => link.status == PcViewStatus.ready);
      expect(calls, 2);
    });
  });
}
