import 'dart:io';

/// The native Harmony channel returns POSIX-style rooted paths. On Windows,
/// keep the fixture on the test's working drive so a leading slash still
/// resolves to the same file through Dart IO.
Future<Directory> nativePrivateFixture(String prefix) async {
  if (!Platform.isWindows) return Directory.systemTemp.createTemp(prefix);
  final scratch = await Directory('.dart_tool').absolute.create(recursive: true);
  final created = await scratch.createTemp(prefix);
  final componentNames = created.uri.pathSegments.skip(1).where((part) => part.isNotEmpty);
  final path = componentNames.join('/');
  return Directory('/$path');
}
