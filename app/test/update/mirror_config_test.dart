import 'package:dsh_app/update/update_config.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart' show fixtureFeed;

void main() {
  test('accepts only explicit unique HTTPS feed and mirror URLs', () {
    final sources = buildUpdateSources(
      feed: fixtureFeed,
      mirror: 'https://mirror.example.invalid/mobile',
      mirrors: 'https://mirror.example.invalid/mobile/, http://insecure.example.invalid/, '
          'https://name@example.invalid/,https://query.example.invalid/?x=1,'
          'https://fragment.example.invalid/#x,https://backup.example.invalid',
    );
    expect(sources.feeds.map((url) => '$url'), [
      fixtureFeed,
      'https://mirror.example.invalid/mobile/update.json',
      'https://backup.example.invalid/update.json',
    ]);
  });

  test('downloads preserve only signed URLs from configured origins, in supplied order', () {
    final sources = buildUpdateSources(feed: fixtureFeed, mirror: 'https://mirror.example.invalid/mobile');
    final feedApk = Uri.parse('https://updates.example.invalid/phone.apk');
    final mirrorApk = Uri.parse('https://mirror.example.invalid/mobile/phone.apk');
    final urls = sources.downloadUrls([
      Uri.parse('https://github.com/example/release/phone.apk'),
      Uri.parse('http://updates.example.invalid/phone.apk'),
      Uri.parse('https://updates.example.invalid:8080/phone.apk'),
      mirrorApk,
      feedApk,
      feedApk,
    ]);
    expect(urls.map((url) => url.url), [mirrorApk, feedApk]);
    expect(sources.downloadUrls([feedApk]).map((url) => url.url), [feedApk]);
  });
}
