import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import 'release.dart';
import 'update_config.dart';
import 'update_http.dart';

enum CheckFailure { network, rateLimited, noRelease, badResponse }

sealed class CheckResult {
  const CheckResult();
}

final class CheckFound extends CheckResult {
  const CheckFound(this.release, this.signed);
  final ReleaseInfo release;
  final SignedUpdateManifest signed;
}

final class CheckFailed extends CheckResult {
  const CheckFailed(this.failure, {this.attempts = const []});
  final CheckFailure failure;
  final List<(String, CheckFailure)> attempts;
}

/// Keep the exact signed bytes so a cached offer undergoes the same checks as
/// a fresh response. Older unsigned caches fail closed.
final class SignedUpdateManifest {
  const SignedUpdateManifest(this.feed, this.bytes, this.signature);

  final Uri feed;
  final List<int> bytes;
  final String signature;

  String encode() => jsonEncode({'feed': '$feed', 'bytes': base64Encode(bytes), 'signature': signature});

  static SignedUpdateManifest decode(String text) {
    final map = jsonDecode(text) as Map<String, dynamic>;
    return SignedUpdateManifest(
      Uri.parse(map['feed'] as String),
      base64Decode(map['bytes'] as String),
      map['signature'] as String,
    );
  }
}

class UpdateChecker {
  const UpdateChecker({required this.http, required this.sources});

  final UpdateHttp http;
  final UpdateSources sources;
  static const _timeout = Duration(seconds: 12);

  List<int>? get _key {
    try {
      final bytes = base64Decode(sources.publicKey);
      return bytes.length == 32 ? bytes : null;
    } on FormatException {
      return null;
    }
  }

  Future<ReleaseInfo> verify(SignedUpdateManifest signed) async {
    final key = _key;
    if (key == null || !sources.feeds.contains(signed.feed) || !sources.allows(signed.feed)) {
      throw const FormatException('update source or verification key is not configured');
    }
    final signature = base64Decode(signed.signature.trim());
    if (signature.length != 64 ||
        !await Ed25519().verify(
          signed.bytes,
          signature: Signature(signature, publicKey: SimplePublicKey(key, type: KeyPairType.ed25519)),
        )) {
      throw const FormatException('update manifest signature invalid');
    }

    final release = parseUpdateManifest(jsonDecode(utf8.decode(signed.bytes)), base: signed.feed);
    final page = release.pageUrl;
    if (release.apks.values.any((asset) => asset.sha256 == null || !sources.allows(asset.url)) ||
        (page != null && !sources.allows(page))) {
      throw const FormatException('update manifest has an untrusted asset or page');
    }
    return release;
  }

  Future<CheckResult> check() async {
    if (sources.feeds.isEmpty) return const CheckFailed(CheckFailure.noRelease);
    if (_key == null) return const CheckFailed(CheckFailure.badResponse);
    final attempts = <(String, CheckFailure)>[];
    CheckFound? latest;
    for (final feed in sources.feeds) {
      try {
        final bytes = await _fetch(feed, maxBytes: 2 * 1024 * 1024);
        final signatureUrl = feed.replace(path: '${feed.path}.sig');
        final sig = ascii.decode(await _fetch(signatureUrl, maxBytes: 256));
        final manifest = SignedUpdateManifest(feed, bytes, sig);
        final release = await verify(manifest);
        if (latest == null || release.version.isNewerThan(latest.release.version)) {
          latest = CheckFound(release, manifest);
        }
      } on CheckFailure catch (failure) {
        attempts.add((feed.host, failure));
      } on Object {
        attempts.add((feed.host, CheckFailure.badResponse));
      }
    }
    return latest ?? CheckFailed(
      attempts.map((entry) => entry.$2).firstWhere(
        (failure) => failure != CheckFailure.noRelease,
        orElse: () => CheckFailure.noRelease,
      ),
      attempts: attempts,
    );
  }

  Future<List<int>> _fetch(Uri url, {required int maxBytes}) async {
    if (!sources.allows(url)) throw CheckFailure.badResponse;
    final UpdateHttpResponse response;
    try {
      response = await http.get(url, headers: const {'cache-control': 'no-cache'}, timeout: _timeout);
    } on Object {
      throw CheckFailure.network;
    }
    if (response.status != HttpStatus.ok) {
      await response.discard();
      throw switch (response.status) {
        404 => CheckFailure.noRelease,
        429 => CheckFailure.rateLimited,
        >= 500 => CheckFailure.network,
        _ => CheckFailure.badResponse,
      };
    }
    return response.bytes(maxBytes: maxBytes, timeout: _timeout);
  }
}
