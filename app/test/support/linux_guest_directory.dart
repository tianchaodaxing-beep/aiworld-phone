import 'dart:async';
import 'dart:io';

String _guestPath(String path) => path.replaceAll(Platform.pathSeparator, '/');

/// Presents native files and watch events with the Linux guest's path syntax.
class LinuxGuestDirectory implements Directory {
  LinuxGuestDirectory(this._directory);

  final Directory _directory;

  @override
  String get path => _guestPath(_directory.path);

  @override
  Uri get uri => _directory.uri;

  @override
  Directory get parent => _directory.parent;

  @override
  bool existsSync() => _directory.existsSync();

  @override
  void createSync({bool recursive = false}) => _directory.createSync(recursive: recursive);

  @override
  void deleteSync({bool recursive = false}) => _directory.deleteSync(recursive: recursive);

  @override
  Directory renameSync(String newPath) => LinuxGuestDirectory(_directory.renameSync(newPath));

  @override
  List<FileSystemEntity> listSync({bool recursive = false, bool followLinks = true}) => [
    for (final entry in _directory.listSync(recursive: recursive, followLinks: followLinks))
      switch (entry) {
        Directory directory => LinuxGuestDirectory(directory),
        File file => File(_guestPath(file.path)),
        Link link => Link(_guestPath(link.path)),
        _ => entry,
      },
  ];

  @override
  Stream<FileSystemEvent> watch({int events = FileSystemEvent.all, bool recursive = false}) =>
      _directory.watch(events: events, recursive: recursive).map((event) {
        final path = _guestPath(event.path);
        return switch (event) {
          FileSystemCreateEvent() => FileSystemCreateEvent(path, event.isDirectory),
          FileSystemDeleteEvent() => FileSystemDeleteEvent(path, false),
          FileSystemModifyEvent() => FileSystemModifyEvent(path, event.isDirectory, event.contentChanged),
          FileSystemMoveEvent() => FileSystemMoveEvent(
            path,
            event.isDirectory,
            event.destination == null ? null : _guestPath(event.destination!),
          ),
        };
      });

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}


Future<T> withLinuxGuestWatch<T>(Future<T> Function() action) {
  if (!Platform.isWindows) return action();
  final parent = Zone.current;
  return IOOverrides.runZoned(action, createDirectory: (path) {
    final directory = parent.run(() => Directory(path));
    return _guestPath(path).endsWith('/dsh-go') ? LinuxGuestDirectory(directory) : directory;
  });
}
