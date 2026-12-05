import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:dsh_app/phone/link/phone_link.dart';
import 'package:dsh_app/phone/link/phone_link_protocol.dart';

Uint8List bytes(String message) => Uint8List.fromList(utf8.encode(message));

void main() {
  final token = base64Url.encode(List<int>.generate(32, (i) => i)).replaceAll('=', '');

  test('MCP before the pairing handshake is rejected', () {
    expect(acceptsPhoneLinkHandshake('{"jsonrpc":"2.0","id":1,"method":"initialize"}', token), isFalse);
  });

  test('incorrect token and extra data fail closed', () {
    final wrong = '${token[0] == 'A' ? 'B' : 'A'}${token.substring(1)}';
    expect(acceptsPhoneLinkHandshake('$phoneLinkHello$wrong', token), isFalse);
    expect(acceptsPhoneLinkHandshake('$phoneLinkHello$token ', token), isFalse);
    expect(acceptsPhoneLinkHandshake('$phoneLinkHello$token', token), isTrue);
  });

  test('native task admission is never reached before a correct handshake', () async {
    var opened = 0;
    Future<String?> open() async {
      opened++;
      return 'native-session';
    }

    expect(await openAuthenticatedPhoneLink('{"method":"tools/call"}', token, open), isNull);
    expect(await openAuthenticatedPhoneLink('${phoneLinkHello}wrong', token, open), isNull);
    expect(opened, 0);
    expect(await openAuthenticatedPhoneLink('$phoneLinkHello$token', token, open), 'native-session');
    expect(opened, 1);
  });

  test('newline framing preserves split UTF-8 and pipelined JSON-RPC', () async {
    final input = bytes('$phoneLinkHello$token\n{"method":"tools/call","id":2,"text":"测试"}\n');
    final chunks = input.map((byte) => Uint8List.fromList([byte]));
    final lines = await phoneLinkFrames(Stream.fromIterable(chunks)).toList();
    expect(lines, ['$phoneLinkHello$token', '{"method":"tools/call","id":2,"text":"测试"}']);
    expect(isPhoneLinkToolCall(lines[1]), isTrue);
    expect(isPhoneLinkToolCall('{"method":"ping","id":9}'), isFalse);
    expect(isPhoneLinkToolCall('{"method":"tools/call"}'), isFalse);
  });

  test('truncated, invalid UTF-8 and oversized frames are rejected', () async {
    for (final input in [
      bytes('partial'),
      Uint8List.fromList([255, 10]),
      Uint8List(phoneLinkMaxLineBytes + 1),
    ]) {
      await expectLater(phoneLinkFrames(Stream.value(input)), emitsError(isA<FormatException>()));
    }
  });

  test('relay defaults off and requires a pinned fingerprint and valid ports', () {
    const defaults = PhoneLinkConfig();
    expect(defaults.enabled, isFalse);
    expect(defaults.valid, isFalse);
    final values = {
      ...defaults.toJson(),
      'enabled': true,
      'host': 'example.invalid',
      'user': 'phone',
      'fingerprint': 'SHA256:${'A' * 43}',
    };
    expect(PhoneLinkConfig.fromJson(values).valid, isTrue);
    expect(PhoneLinkConfig.fromJson({...values, 'remotePort': 65536}).valid, isFalse);
    expect(PhoneLinkConfig.fromJson({...values, 'sshPort': 0}).valid, isFalse);
    expect(PhoneLinkConfig.fromJson({...values, 'fingerprint': 'SHA256:wrong'}).valid, isFalse);
  });
}
