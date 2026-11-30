/// Update origins and the Ed25519 verification key are supplied by the build.
library;

const _feed = String.fromEnvironment('DSH_UPDATE_FEED');
const _mirror = String.fromEnvironment('DSH_UPDATE_MIRROR');
const _mirrors = String.fromEnvironment('DSH_UPDATE_MIRRORS');
const _publicKey = String.fromEnvironment('DSH_UPDATE_PUBLIC_KEY');

UpdateSources defaultUpdateSources() => buildUpdateSources(
  feed: _feed,
  mirror: _mirror,
  mirrors: _mirrors,
  publicKey: _publicKey,
);

Uri? _https(String text) {
  final url = Uri.tryParse(text.trim());
  return url != null && url.scheme == 'https' && url.host.isNotEmpty &&
          url.userInfo.isEmpty && !url.hasFragment
      ? url
      : null;
}

Uri? _directory(String text) {
  final url = _https(text);
  if (url == null || url.hasQuery) return null;
  return url.path.endsWith('/') ? url : Uri.parse('$url/');
}

UpdateSources buildUpdateSources({
  String feed = '',
  String mirror = '',
  String mirrors = '',
  String publicKey = '',
}) {
  final primary = _https(feed);
  final copies = [for (final value in [mirror, ...mirrors.split(',')]) ?_directory(value)];
  return UpdateSources(
    feeds: {
      ?primary,
      for (final copy in copies) copy.resolve(updateManifestName),
    }.toList(growable: false),
    publicKey: publicKey.trim(),
  );
}

class UpdateSources {
  const UpdateSources({this.feeds = const [], this.publicKey = ''});

  final List<Uri> feeds;
  /// Base64 of the 32 raw Ed25519 public-key bytes.
  final String publicKey;

  bool allows(Uri url) =>
      _https(url.toString()) != null && feeds.any((feed) => feed.origin == url.origin);

  List<DownloadUrl> downloadUrls(List<Uri> urls) => [
    for (final url in urls.where(allows).toSet())
      DownloadUrl(url, mirrorId: null, label: url.host),
  ];
}

class DownloadUrl {
  const DownloadUrl(this.url, {required this.mirrorId, required this.label, this.headers = const {}});

  final Uri url;
  final String? mirrorId;
  final String label;
  final Map<String, String> headers;

  @override
  String toString() => url.toString();
}

const updateManifestName = 'update.json';
const checksumsName = 'SHA256SUMS';
