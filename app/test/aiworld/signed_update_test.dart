import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dsh_app/update/checker.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:dsh_app/update/update_http.dart';

const _feed = 'https://updates.example.invalid/app/update.json';
const _body = '{"schema":1,"version":"1.0.1+2","assets":{"arm64":'
    '{"name":"phone.apk","url":"phone.apk","sha256":"'
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"}}}';

class _Http implements UpdateHttp {
  _Http(this.responses);
  final Map<String, String> responses;
  final requested = <String>[];

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    requested.add(url.toString());
    final body = responses[url.toString()];
    return UpdateHttpResponse(status: body == null ? 404 : 200, body: Stream.value(utf8.encode(body ?? '')));
  }
}

void main() {
  test('unconfigured builds have no update route or HTTP request', () async {
    final sources = defaultUpdateSources();
    expect(sources.feeds, isEmpty);
    expect(sources.publicKey, isEmpty);
    final http = _Http({});
    expect(await UpdateChecker(http: http, sources: sources).check(), isA<CheckFailed>());
    expect(http.requested, isEmpty);
  });

  test('explicit update sources accept only HTTPS and have no implicit fallback', () {
    final sources = buildUpdateSources(
      feed: _feed,
      mirror: 'https://mirror.example.invalid/mobile',
      mirrors: 'http://invalid.example/,https://backup.example.invalid/',
    );
    expect(sources.feeds.map((uri) => '$uri'), [
      _feed,
      'https://mirror.example.invalid/mobile/update.json',
      'https://backup.example.invalid/update.json',
    ]);
    expect(sources.allows(Uri.parse('https://arbitrary.example.invalid/phone.apk')), isFalse);
  });

  test('the Pages feed allows its APK and rejects the GitHub Release asset origin', () {
    const feed = 'https://tianchaodaxing-beep.github.io/aiworld-phone/arm64/update.json';
    final sources = buildUpdateSources(feed: feed);
    const apk = 'aiworld-phone-1.2.3-arm64.apk';

    expect(sources.allows(Uri.parse(feed).resolve(apk)), isTrue);
    expect(sources.allows(Uri.parse('https://release-assets.githubusercontent.com/$apk')), isFalse);
  });

  test('signature matches exact bytes, and missing or wrong signatures fail closed', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final otherKey = await algorithm.newKeyPair();
    final public = await key.extractPublicKey();
    final good = base64Encode((await algorithm.sign(utf8.encode(_body), keyPair: key)).bytes);
    final wrong = base64Encode((await algorithm.sign(utf8.encode(_body), keyPair: otherKey)).bytes);
    final sources = buildUpdateSources(feed: _feed, publicKey: base64Encode(public.bytes));
    final http = _Http({_feed: _body, '$_feed.sig': good});
    final checker = UpdateChecker(http: http, sources: sources);
    final found = (await checker.check()) as CheckFound;
    expect(found.release.apks.values.single.url.toString(), 'https://updates.example.invalid/app/phone.apk');
    expect(http.requested, [_feed, '$_feed.sig']);
    expect((await checker.verify(SignedUpdateManifest.decode(found.signed.encode()))).version.name, '1.0.1');

    http.responses['$_feed.sig'] = wrong;
    expect(await checker.check(), isA<CheckFailed>());
    http.responses.remove('$_feed.sig');
    expect(await checker.check(), isA<CheckFailed>());
    http.responses['$_feed.sig'] = good;
    http.responses[_feed] = '$_body ';
    expect(await checker.check(), isA<CheckFailed>());
  });

  test('a valid signature without a signed APK hash or approved origin is refused', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final sources = buildUpdateSources(feed: _feed, publicKey: base64Encode((await key.extractPublicKey()).bytes));
    for (final body in [
      _body.replaceFirst('0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef', ''),
      _body.replaceFirst('"url":"phone.apk"', '"url":"https://different.example.invalid/phone.apk"'),
    ]) {
      final sig = await algorithm.sign(utf8.encode(body), keyPair: key);
      final checker = UpdateChecker(http: _Http({_feed: body, '$_feed.sig': base64Encode(sig.bytes)}), sources: sources);
      expect(await checker.check(), isA<CheckFailed>());
    }
  });
}
