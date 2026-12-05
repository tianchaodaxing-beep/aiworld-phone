import 'dart:convert';
import 'dart:typed_data';

const phoneLinkHello = 'AIWORLD-PHONE-LINK/1 ';
const phoneLinkAck = 'AIWORLD-PHONE-LINK/1 OK\n';
const phoneLinkMaxLineBytes = 1024 * 1024;

/// The first frame must authenticate; later frames are passed to native MCP.
bool acceptsPhoneLinkHandshake(String frame, String token) {
  final expected = '$phoneLinkHello$token';
  if (frame.length != expected.length) return false;
  var difference = 0;
  for (var i = 0; i < expected.length; i++) {
    difference |= frame.codeUnitAt(i) ^ expected.codeUnitAt(i);
  }
  return difference == 0;
}

/// Open native authority only for an authenticated first frame.
Future<String?> openAuthenticatedPhoneLink(String frame, String token, Future<String?> Function() open) async =>
    acceptsPhoneLinkHandshake(frame, token) ? open() : null;

/// Bounded, strict UTF-8 newline framing. EOF never commits a partial request.
Stream<String> phoneLinkFrames(Stream<Uint8List> source) async* {
  final line = BytesBuilder(copy: false);
  await for (final chunk in source) {
    var start = 0;
    while (start < chunk.length) {
      final newline = chunk.indexOf(10, start);
      final end = newline == -1 ? chunk.length : newline;
      if (line.length + end - start > phoneLinkMaxLineBytes) {
        throw const FormatException('Oversized phone link frame');
      }
      line.add(Uint8List.sublistView(chunk, start, end));
      if (newline != -1) yield utf8.decode(line.takeBytes());
      start = end + 1;
    }
  }
  if (line.isNotEmpty) throw const FormatException('Incomplete phone link frame');
}

Map<String, Object?>? phoneLinkJson(String line) {
  try {
    final value = jsonDecode(line);
    return value is Map<String, Object?> ? value : null;
  } on FormatException {
    return null;
  }
}

bool isPhoneLinkToolCall(String line) {
  final message = phoneLinkJson(line);
  return message?['method'] == 'tools/call' && message?.containsKey('id') == true;
}
