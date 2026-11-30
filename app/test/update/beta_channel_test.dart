import 'package:dsh_app/update/checker.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('unconfigured phase one never contacts an old public or beta feed', () async {
    final http = FakeHttp();
    final result = await UpdateChecker(http: http, sources: defaultUpdateSources()).check() as CheckFailed;
    expect(result.failure, CheckFailure.noRelease);
    expect(http.requests, isEmpty);
  });

  test('an unsigned legacy beta offer is rejected before it can be restored', () async {
    final checker = UpdateChecker(http: FakeHttp(), sources: signedSources());
    final oldOffer = SignedUpdateManifest(
      Uri.parse('https://beta.example.invalid/update.json'),
      const [],
      '',
    );
    await expectLater(checker.verify(oldOffer), throwsFormatException);
  });

  test('download routes cannot carry over a legacy beta origin', () {
    final apk = Uri.parse('https://updates.example.invalid/phone.apk');
    final beta = Uri.parse('https://beta.example.invalid/phone.apk');
    final routes = signedSources().downloadUrls([beta, apk, beta]);
    expect(routes.map((route) => route.url), [apk]);
    expect(routes.single.headers, isEmpty);
  });
}
