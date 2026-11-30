import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// What the update code needs from HTTP: one GET with a streamed body. A seam
/// so tests never touch the network.
abstract interface class UpdateHttp {
  /// Resolves once the response headers are in; [timeout] covers connecting
  /// and waiting for them, not the body.
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  });
}

class UpdateHttpResponse {
  UpdateHttpResponse({required this.status, required this.body, this.headers = const {}, this.contentLength});

  final int status;

  /// Lowercase header names.
  final Map<String, String> headers;

  /// Null when the server didn't say.
  final int? contentLength;
  final Stream<List<int>> body;

  /// Reads the body as UTF-8, refusing more than [maxBytes].
  Future<String> text({int maxBytes = 2 * 1024 * 1024, Duration timeout = const Duration(seconds: 20)}) async =>
      utf8.decode(await bytes(maxBytes: maxBytes, timeout: timeout), allowMalformed: true);

  Future<List<int>> bytes({required int maxBytes, required Duration timeout}) async {
    final bytes = <int>[];
    await for (final chunk in body.timeout(timeout)) {
      bytes.addAll(chunk);
      if (bytes.length > maxBytes) throw const HttpException('response too large');
    }
    return bytes;
  }

  /// Drops the body (frees the connection).
  Future<void> discard() async {
    try {
      final subscription = body.listen(null, cancelOnError: true);
      await subscription.asFuture<void>().timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          unawaited(subscription.cancel().catchError((Object _) {}));
        },
      );
    } catch (_) {}
  }
}

/// The real thing, on dart:io.
class IoUpdateHttp implements UpdateHttp {
  const IoUpdateHttp({this.followRedirects = true});

  final bool followRedirects;

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    // Own the complete redirect chain independently of concurrent GETs.
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..idleTimeout = const Duration(seconds: 5)
      ..userAgent = 'aiworld-phone-updater';
    try {
      final request = await client.getUrl(url).timeout(timeout);
      request.followRedirects = followRedirects;
      headers.forEach(request.headers.set);
      final response = await request.close().timeout(
        timeout,
        onTimeout: () {
          request.abort();
          throw TimeoutException('Update response headers timed out', timeout);
        },
      );
      final names = <String, String>{};
      response.headers.forEach((name, values) => names[name.toLowerCase()] = values.join(', '));
      // Stop reuse; the final response body still owns its active connection.
      client.close();
      return UpdateHttpResponse(
        status: response.statusCode,
        headers: names,
        contentLength: response.contentLength >= 0 ? response.contentLength : null,
        body: response,
      );
    } catch (_) {
      // Includes hidden redirect requests and a getUrl still connecting.
      client.close(force: true);
      rethrow;
    }
  }
}
