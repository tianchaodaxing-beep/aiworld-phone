/// Kotlin literals, including strings inside string-template expressions.
Iterable<({String value, int offset})> kotlinStrings(String source) sync* {
  final scanner = _KotlinScanner(source);
  scanner.code();
  yield* scanner.strings;
}

final _token = RegExp(r'''//|/\*|'|"''');
final _unicodeEscape = RegExp(r'^[0-9a-fA-F]{4}$');

class _KotlinScanner {
  _KotlinScanner(this.source);

  final String source;
  final strings = <({String value, int offset})>[];
  int index = 0;

  void code({bool template = false}) {
    var brackets = 0;
    while (index < source.length) {
      if (!template) {
        final next = _token.allMatches(source, index).firstOrNull;
        if (next == null) return;
        index = next.start;
      }
      if (source.startsWith('//', index)) {
        final end = source.indexOf('\n', index + 2);
        index = end == -1 ? source.length : end + 1;
      } else if (source.startsWith('/*', index)) {
        comment();
      } else if (source[index] == "'") {
        index++;
        while (index < source.length) {
          final char = source[index++];
          if (char == "'") break;
          if (char == r'\' && index < source.length) index++;
        }
      } else if (source[index] == '"') {
        string();
      } else {
        final char = source[index++];
        if (char == '{') brackets++;
        if (char == '}' && brackets-- == 0) return;
      }
    }
  }

  void comment() {
    var depth = 1;
    index += 2;
    while (index < source.length && depth > 0) {
      if (source.startsWith('/*', index)) {
        depth++;
        index += 2;
      } else if (source.startsWith('*/', index)) {
        depth--;
        index += 2;
      } else {
        index++;
      }
    }
  }

  void string() {
    final start = index;
    final raw = source.startsWith('"""', index);
    index += raw ? 3 : 1;
    final text = StringBuffer();
    while (index < source.length) {
      if (raw && source.startsWith('"""', index)) {
        index += 3;
        while (index < source.length && source[index] == '"') {
          text.write('"');
          index++;
        }
        break;
      }
      if (source.startsWith(r'${', index)) {
        index += 2;
        code(template: true);
        text.write(' ');
        continue;
      }
      final char = source[index++];
      if (!raw && char == '"') break;
      if (!raw && char == r'\' && index < source.length) {
        final escaped = source[index++];
        if (escaped == 'u' && index + 4 <= source.length) {
          final hex = source.substring(index, index + 4);
          if (_unicodeEscape.hasMatch(hex)) {
            text.writeCharCode(int.parse(hex, radix: 16));
            index += 4;
            continue;
          }
        }
        text.write(switch (escaped) {
          'n' => '\n',
          'r' => '\r',
          't' => '\t',
          _ => escaped,
        });
      } else {
        text.write(char);
      }
    }
    strings.add((value: text.toString(), offset: start));
  }
}
