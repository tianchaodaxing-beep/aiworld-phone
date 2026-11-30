import 'package:dsh_app/update/checker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('manifest and detached signature requests send only the cache directive', () async {
    final http = FakeHttp.signed({
      fixtureFeed: (_, _) => textResponse('{"schema":1,"version":"1.2.0"}'),
    });
    expect(await UpdateChecker(http: http, sources: signedSources()).check(), isA<CheckFound>());
    expect(http.urls, [fixtureFeed, '$fixtureFeed.sig']);
    for (final (_, headers) in http.requests) {
      expect(headers, {'cache-control': 'no-cache'});
    }
  });
}
