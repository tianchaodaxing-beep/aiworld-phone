import 'dart:convert';
import 'dart:typed_data';

import 'package:dsh_app/share_hosted/hosted_client.dart';
import 'package:dsh_app/share_hosted/hosted_crypto.dart';
import 'package:dsh_app/share_hosted/hosted_link.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A share host in memory, behaving like services/share-worker.
class FakeHost {
  final blobs = <String, Uint8List>{};
  final tokens = <String, String>{};
  final requests = <http.Request>[];
  int? failWith;
  var _n = 0;

  // Storage tests inject completed operations, independent of the retail network gate.
  HostedShareClient storageFixture({String origin = 'https://go.example'}) => StorageFixtureClient(
    onUpload: (file, ttl, title) async {
      final key = newHostedKey();
      final response = await client.post(
        Uri.parse('$origin/api/v1/c?ttl=${ttl.wire}'),
        headers: {'Content-Type': 'application/octet-stream'},
        body: sealHosted(file, key),
      );
      if (response.statusCode != 201) {
        throw const HostedShareException(HostedShareError.unavailable);
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return HostedLink(
        id: data['id'] as String,
        key: encodeHostedKey(key),
        deleteToken: data['deleteToken'] as String,
        title: title ?? '对话',
        createdAt: DateTime.utc(2026, 10, 25),
        expiresAt: DateTime.tryParse('${data['expiresAt']}'),
        ttl: ttl,
        origin: origin,
      );
    },
    onDelete: (link) async {
      final response = await client.delete(
        Uri.parse('${link.origin}/api/v1/c/${link.id}'),
        headers: {'Authorization': 'Bearer ${link.deleteToken}'},
      );
      if (response.statusCode != 204 && response.statusCode != 404) {
        throw const HostedShareException(HostedShareError.unavailable);
      }
    },
  );

  late final client = MockClient((request) async {
    requests.add(request);
    if (failWith case final status?) return http.Response('{"error":"x"}', status, headers: {'retry-after': '120'});
    final path = request.url.path;
    if (request.method == 'POST' && path == '/api/v1/c') {
      if (request.headers['Content-Type'] != 'application/octet-stream') return http.Response('', 415);
      final ttl = request.url.queryParameters['ttl'];
      final id =
          '${ttl == '7d'
              ? 'A'
              : ttl == 'forever'
              ? 'z'
              : 'M'}${(++_n).toString().padLeft(9, '0')}';
      blobs[id] = request.bodyBytes;
      tokens[id] = 'token-$id-0123456789';
      return http.Response(
        jsonEncode({
          'id': id,
          'deleteToken': tokens[id],
          'expiresAt': ttl == 'forever' ? null : '2026-11-24T00:00:00.000Z',
        }),
        201,
      );
    }
    final match = RegExp(r'^/api/v1/c/(\w+)$').firstMatch(path);
    if (match == null) return http.Response('', 404);
    final id = match.group(1)!;
    if (request.method == 'GET') {
      final blob = blobs[id];
      return blob == null ? http.Response('', 404) : http.Response.bytes(blob, 200);
    }
    if (request.method == 'DELETE') {
      if (!blobs.containsKey(id)) return http.Response('', 404);
      if (request.headers['Authorization'] != 'Bearer ${tokens[id]}') return http.Response('', 403);
      blobs.remove(id);
      return http.Response('', 204);
    }
    return http.Response('', 405);
  });
}

class StorageFixtureClient extends HostedShareClient {
  StorageFixtureClient({this.onUpload, this.onDelete});

  final Future<HostedLink> Function(Uint8List, HostedTtl, String?)? onUpload;
  final Future<void> Function(HostedLink)? onDelete;

  @override
  Future<HostedLink> upload(Uint8List file, HostedTtl ttl, {String? title}) =>
      onUpload == null ? super.upload(file, ttl, title: title) : onUpload!(file, ttl, title);

  @override
  Future<void> delete(HostedLink link) => onDelete == null ? super.delete(link) : onDelete!(link);
}

void main() {
  final file = Uint8List.fromList(utf8.encode('{"dshgo":2,"kind":"conversation","name":"Fixture"}'));
  final now = DateTime.utc(2026, 10, 25, 8);
  final link = HostedLink(
    id: 'M000000001',
    key: encodeHostedKey(newHostedKey()),
    deleteToken: 'fixture',
    title: 'Fixture',
    createdAt: now,
    ttl: HostedTtl.month,
    origin: 'https://go.example',
  );
  final requests = <http.Request>[];
  late HostedShareClient client;

  Matcher error(HostedShareError kind) =>
      throwsA(isA<HostedShareException>().having((exception) => exception.kind, 'kind', kind));

  setUp(() {
    requests.clear();
    final transport = MockClient((request) async {
      requests.add(request);
      return http.Response('{}', 503);
    });
    addTearDown(transport.close);
    client = HostedShareClient(client: transport, origin: link.origin, clock: () => now);
  });

  test('upload is unavailable for every retention period before sending any bytes', () async {
    for (final ttl in HostedTtl.values) {
      await expectLater(client.upload(file, ttl, title: 'Fixture'), error(HostedShareError.unavailable));
    }
    expect(requests, isEmpty);
  });

  test('opening a valid historical share link sends no request', () async {
    expect(parseHostedUrl(link.url)?.id, link.id);
    await expectLater(client.download(link.url), error(HostedShareError.unavailable));
    expect(requests, isEmpty);
  });

  test('deleting a historical share link sends neither a request nor its deletion credential', () async {
    await expectLater(client.delete(link), error(HostedShareError.unavailable));
    expect(requests, isEmpty);
  });

  test('broken and foreign links are still rejected locally', () async {
    for (final url in ['invalid', link.url.replaceFirst('go.example', 'other.example')]) {
      await expectLater(client.download(url), error(HostedShareError.broken));
    }
    expect(requests, isEmpty);
  });

  test('links survive a round trip through storage', () {
    final link = HostedLink(
      id: 'M000000001',
      key: encodeHostedKey(newHostedKey()),
      deleteToken: 'tok',
      title: '标题',
      createdAt: now,
      ttl: HostedTtl.month,
      expiresAt: now.add(const Duration(days: 30)),
      origin: 'https://go.example',
    );
    final back = HostedLink.fromJson(jsonDecode(jsonEncode(link.toJson())))!;
    expect(back.url, link.url);
    expect(back.deleteToken, 'tok');
    expect(back.expiresAt, link.expiresAt);
    expect(back.ttl, HostedTtl.month);
    expect(HostedLink.fromJson({'id': 'bad'}), isNull);
    expect(HostedLink.fromJson({...link.toJson(), 'k': 'short'}), isNull);
    expect(HostedLink.fromJson({...link.toJson(), 'origin': 'http://evil'})!.origin, isEmpty);
  });
}
