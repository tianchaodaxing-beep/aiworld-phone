// Fakes for the updater: HTTP routes keyed by URL, a scripted native installer,
// fixture loading, DSHDLT01 patches.

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:dsh_app/update/checker.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:dsh_app/update/installer.dart';
import 'package:dsh_app/update/update_http.dart';

String fixture(String name) => File('test/update/fixtures/$name').readAsStringSync();

typedef Route = FutureOr<UpdateHttpResponse> Function(Uri url, Map<String, String> headers);

const fixtureFeed = 'https://updates.example.invalid/update.json';
const signedOfferKey = 'aiworld_signed_update_latest';

// Deterministic public test vector, independent of the app's build key.
final _fixtureSigner = Ed25519();
final _fixtureKey = _fixtureSigner.newKeyPairFromSeed(List<int>.filled(32, 0));
const _fixturePublicKey = 'O2onvM62pC1io6jQKm8Nc2UyFXcd4kOmOsBIoYtZ2ik=';

UpdateSources signedSources([String feed = fixtureFeed, List<String> more = const []]) =>
    UpdateSources(feeds: [Uri.parse(feed), ...more.map(Uri.parse)], publicKey: _fixturePublicKey);

Future<String> _fixtureSignature(List<int> bytes) async =>
    base64Encode((await _fixtureSigner.sign(bytes, keyPair: await _fixtureKey)).bytes);

Future<String> signedOffer(Object manifest, {String feed = fixtureFeed}) async {
  final bytes = utf8.encode(manifest is String ? manifest : jsonEncode(manifest));
  return SignedUpdateManifest(Uri.parse(feed), bytes, await _fixtureSignature(bytes)).encode();
}

Map<String, dynamic> signedOfferBody(String encoded) =>
    jsonDecode(utf8.decode(SignedUpdateManifest.decode(encoded).bytes)) as Map<String, dynamic>;

/// Unknown URLs fail like an unreachable host.
class FakeHttp implements UpdateHttp {
  FakeHttp([Map<String, Route>? routes]) : this.signed(routes, const []);

  FakeHttp.signed([Map<String, Route>? routes, List<String> feeds = const [fixtureFeed]])
    : routes = routes ?? {},
      _feeds = feeds.map(Uri.parse).toSet();

  final Set<Uri> _feeds;
  final _pendingSignatures = <Uri, Queue<String>>{};

  final Map<String, Route> routes;
  final requests = <(Uri, Map<String, String>)>[];

  List<String> get urls => [for (final (url, _) in requests) url.toString()];

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    requests.add((url, headers));
    final route = routes[url.toString()];
    if (route == null) {
      final pending = _pendingSignatures[url];
      if (pending != null && pending.isNotEmpty) return textResponse(pending.removeFirst());
      throw SocketException('unreachable: ${url.host}');
    }
    final response = await route(url, headers);
    if (!_feeds.contains(url) || response.status != 200) return response;
    final bytes = await response.bytes(maxBytes: 2 * 1024 * 1024, timeout: timeout);
    final signatureUrl = url.replace(path: '${url.path}.sig');
    (_pendingSignatures[signatureUrl] ??= Queue()).add(await _fixtureSignature(bytes));
    return UpdateHttpResponse(
      status: 200,
      headers: response.headers,
      contentLength: bytes.length,
      body: Stream.value(bytes),
    );
  }
}

UpdateHttpResponse textResponse(String body, {int status = 200, Map<String, String> headers = const {}}) {
  final bytes = utf8.encode(body);
  return UpdateHttpResponse(status: status, headers: headers, contentLength: bytes.length, body: Stream.value(bytes));
}

/// Serves [bytes] honouring `Range: bytes=N-`. [dropAfter] cuts the stream
/// with an error after that many bytes of this response.
Route fileRoute(List<int> bytes, {int? dropAfter, bool ranges = true, void Function(int? start)? onRequest}) {
  return (url, headers) {
    final range = RegExp(r'bytes=(\d+)-').firstMatch(headers['range'] ?? '');
    final start = ranges && range != null ? int.parse(range.group(1)!) : 0;
    onRequest?.call(range == null ? null : start);
    if (start >= bytes.length && start > 0) {
      return UpdateHttpResponse(status: 416, body: const Stream.empty());
    }
    final slice = bytes.sublist(start);
    Stream<List<int>> body() async* {
      const chunk = 4;
      for (var i = 0; i < slice.length; i += chunk) {
        if (dropAfter != null && i >= dropAfter) throw const SocketException('connection reset');
        yield slice.sublist(i, i + chunk > slice.length ? slice.length : i + chunk);
      }
    }

    return UpdateHttpResponse(
      status: start > 0 ? 206 : 200,
      headers: {if (start > 0) 'content-range': 'bytes $start-${bytes.length - 1}/${bytes.length}'},
      contentLength: slice.length,
      body: body(),
    );
  };
}

/// Scripted native side; records calls.
class FakeInstaller implements UpdateInstaller {
  FakeInstaller({
    this.app = const InstalledApp(versionName: '1.0.0', versionCode: 1, abi: 'arm64', freeBytes: 8 << 30),
    this.canInstall = true,
    this.inspection = const ApkInspection(
      valid: true,
      packageName: 'io.github.ccch1mneyyy.dsh_app',
      signatureMatches: true,
    ),
    this.result = const InstallResult(InstallStatus.success),
  });

  InstalledApp app;
  bool canInstall;
  ApkInspection inspection;
  InstallResult result;
  final calls = <String>[];

  /// Paths handed to `install`, in order.
  final installed = <String>[];

  /// When set, `install` waits for it (a system dialog that's still open).
  Completer<InstallResult>? pending;

  /// When set, `inspect` waits for it (a slow APK parse).
  Completer<ApkInspection>? pendingInspect;

  /// Resolves once [method] has been called [times] times in all.
  Future<void> called(String method, {int times = 1}) async {
    while (calls.where((c) => c == method).length < times) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  }

  @override
  Future<InstalledApp> installedApp() async => app;

  @override
  Future<bool> canRequestInstalls() async {
    calls.add('canRequestInstalls');
    return canInstall;
  }

  @override
  Future<bool> openInstallPermission() async {
    calls.add('openInstallPermission');
    return true;
  }

  @override
  Future<ApkInspection> inspect(String path) async {
    calls.add('inspect');
    return pendingInspect?.future ?? inspection;
  }

  @override
  Future<InstallResult> install(String path) async {
    calls.add('install');
    installed.add(path);
    return pending?.future ?? result;
  }

  /// What `openWithSystemInstaller` answers.
  bool systemInstallerOpens = true;

  @override
  Future<bool> openWithSystemInstaller(String path) async {
    calls.add('openWithSystemInstaller');
    installed.add(path);
    return systemInstallerOpens;
  }
}

Uint8List _u64(int value) => (ByteData(8)..setUint64(0, value)).buffer.asUint8List();

/// A DSHDLT01 patch from [base] to [target]: the header, then [ops] as they are.
List<int> deltaPatch(List<int> base, List<int> target, List<List<int>> ops) => [
  ...ascii.encode('DSHDLT01'),
  ...sha256.convert(base).bytes,
  ...sha256.convert(target).bytes,
  ..._u64(target.length),
  for (final op in ops) ...op,
];

List<int> deltaCopy(int offset, int length) => [0x01, ..._u64(offset), ..._u64(length)];
List<int> deltaData(List<int> bytes) => [0x02, ..._u64(bytes.length), ...bytes];
const deltaEnd = [0x00];
