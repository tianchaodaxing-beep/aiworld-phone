import 'dart:convert';

import 'package:dsh_app/update/checker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _mirror = 'https://mirror.example.invalid/app/update.json';

String _manifest(String version) => jsonEncode({
  'schema': 1,
  'version': version,
  'assets': {
    'arm64': {'name': 'phone.apk', 'sha256': '1' * 64},
  },
});

void main() {
  final sources = signedSources(fixtureFeed, [_mirror]);

  test('chooses the newest signed release even when an earlier feed qualifies', () async {
    final http = FakeHttp.signed({
      fixtureFeed: (_, _) => textResponse(_manifest('1.2.0')),
      _mirror: (_, _) => textResponse(_manifest('1.3.0')),
    }, [fixtureFeed, _mirror]);
    final result = await UpdateChecker(http: http, sources: sources).check() as CheckFound;
    expect(result.release.version.name, '1.3.0');
    expect(result.signed.feed, Uri.parse(_mirror));
    expect(result.release.apks.values.single.url, Uri.parse('https://mirror.example.invalid/app/phone.apk'));
    expect(http.urls, [fixtureFeed, '$fixtureFeed.sig', _mirror, '$_mirror.sig']);
  });

  test('an unsigned newer primary cannot displace a valid signed mirror', () async {
    final http = FakeHttp.signed({
      fixtureFeed: (_, _) => textResponse(_manifest('9.0.0')),
      _mirror: (_, _) => textResponse(_manifest('1.3.0')),
    }, [_mirror]);
    final result = await UpdateChecker(http: http, sources: sources).check() as CheckFound;
    expect(result.release.version.name, '1.3.0');
    expect(result.signed.feed, Uri.parse(_mirror));
    expect(http.urls, [fixtureFeed, '$fixtureFeed.sig', _mirror, '$_mirror.sig']);
  });

  test('signed HTML still cannot be interpreted as an update manifest', () async {
    final http = FakeHttp.signed({fixtureFeed: (_, _) => textResponse('<html>OK</html>')});
    final result = await UpdateChecker(http: http, sources: signedSources()).check() as CheckFailed;
    expect(result.failure, CheckFailure.badResponse);
    expect(http.urls, [fixtureFeed, '$fixtureFeed.sig']);
  });

  for (final (status, failure) in [
    (404, CheckFailure.noRelease),
    (403, CheckFailure.badResponse),
    (429, CheckFailure.rateLimited),
    (502, CheckFailure.network),
  ]) {
    test('classifies HTTP $status from the configured feed', () async {
      final http = FakeHttp({fixtureFeed: (_, _) => textResponse('', status: status)});
      final result = await UpdateChecker(http: http, sources: signedSources()).check() as CheckFailed;
      expect(result.failure, failure);
      expect(result.attempts, [(Uri.parse(fixtureFeed).host, failure)]);
      expect(http.urls, [fixtureFeed]);
    });
  }

  test('an unreachable configured feed does not trigger a public fallback', () async {
    final http = FakeHttp();
    final result = await UpdateChecker(http: http, sources: signedSources()).check() as CheckFailed;
    expect(result.failure, CheckFailure.network);
    expect(http.urls, [fixtureFeed]);
  });
}
