@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:crypto/crypto.dart';
import 'package:dsh_app/state/product_features.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bare_dsh_exceptions.dart';
import 'closed_translations.dart';
import 'dart_bare_dsh_exceptions.dart';
import 'feature_guards.dart';
import 'feature_use_index.dart';
import 'kotlin_bare_dsh_exceptions.dart';
import 'kotlin_strings.dart';

final _brand = RegExp(
  r'github\.com/ccch1mneyyy/dsh-go|ccch1mneyyy\.github\.io/dsh-go|dshtui\.com|dsh\.r2049\.cn|'
  r'\bDSH[ -]Go\b|\bDeepy\b|鲸鱼?娘',
  caseSensitive: false,
);

// Each scope is owned by a closed entry. The asset directories are read only
// through the gated runtime installation providers.
const _closedDirectories = {
  'lib/companion/': 'ProductFeatures.companion gates companion runtime and persistence.',
  'lib/ui/companion/': 'ProductFeatures.companion gates the room and its routes.',
  'assets/skills/companion-adapt/': 'ProductFeatures.companion gates the skill loader and retires managed copies.',
  'lib/pets/': 'ProductFeatures.pets gates pet settings, rendering and event intake.',
  'lib/ui/pets/': 'ProductFeatures.pets gates pet settings and actions.',
  'assets/skills/pet-theme/': 'ProductFeatures.pets gates the skill loader and retires managed copies.',
  'lib/forum/': 'ProductFeatures.forum gates forum backend and navigation.',
  'lib/ui/forum/': 'ProductFeatures.forum gates forum routes.',
  'lib/remote/relay/': 'ProductFeatures.relay gates backend and host selection.',
  'lib/share_hosted/': 'ProductFeatures.hostedSharing gates hosted requests.',
  'lib/ui/share_hosted/': 'ProductFeatures.hostedSharing gates hosted intake and output.',
  'lib/workshop/': 'ProductFeatures.workshop requires pluginMarket and a configured origin.',
  'lib/ui/workshop/': 'ProductFeatures.workshop gates the workshop UI.',
  'assets/companion/': 'The companion WebView and prompts are absent from the Flutter asset manifest.',
};

const _forkNotice = 'hubAboutForkNotice';
const _creditLink = 'https://github.com/tianchaodaxing-beep/aiworld-phone';

// Allow the exact internal token, so a brand or public URL next to it still
// fails. These match managed skill IDs and existing local bridge paths.
final _internalTokens = RegExp(
  // Existing workspace directories and file formats are shared with the engine.
  r'(?:(?:\.dsh|opt)/dsh-go|/dsh-go(?:/ui(?:\.status)?\.json|/plugins/|/v1|$))|'
  r'\.dsh-go[.-](?:json|part|tmp|l2s-|tawc-|direct-path-alias)|'
  r'(?<![\w-])dsh-go(?:-staging|\.json)\b|'
  // SDK example path and its disposable checker directory.
  r'examples/plugins/dsh-go-example-readaloud\b|(?<![\w-])dsh-go-check-|'
  // These are skill, preset and question IDs, not display names.
  r'(?<![\w-])(?:preset-)?dsh-go-(?:guide|support|plugin|ui|diagnostics(?:-policy)?|'
  r'companion-full|schedule-authorization-)(?![\w-])|'
  // Existing native-plugin, bridge and MCP protocol identifiers.
  r'(?<![\w-])(?:x-dsh-go|dsh-go-bridge|dsh-go\.(?:panel|chat)|'
  r'dsh-go:(?:managed|plugins)?|dsh-go-(?:tab|island)=)(?![\w-])|'
  r'(?<![\w-])dsh-go/(?:(?:view|media(?:/catalog)?|phone-(?:caller|skills|run-end))\b|http-|$)|'
  // Browser integration selectors, CSS custom properties and hop parameters.
  r'(?<![\w-])(?:data-dsh-go-island(?:-form)?|--dsh-go-island-(?:top|bottom|pad-x|pad-y)|'
  r'dsh-go-island-(?:theme|css|hop)|dsh-go-hop)(?![\w-])|'
  // On-device phone engine provider and context IDs.
  r"(?<![\w-])(?:dsh-go-phone(?:-skills)?|dsh-go:phone-skills)(?![\w-])",
);

// Match comments with strings so a quote in a comment never starts a string.
final _kotlinTokens = RegExp(
  r'//[^\r\n]*|/\*[\s\S]*?\*/|"""[\s\S]*?"""|"(?:\\.|[^"\\\r\n])*"|'
  r"'(?:\\.|[^'\\\r\n])+'",
);

bool _skipFile(String path) {
  if (_closedDirectories.keys.any(path.startsWith)) return true;
  // Vector masters generate raster tiles; only assets/tiles/glassy is bundled.
  if (path.startsWith('assets/tiles/duotone/') || path.startsWith('assets/tiles/geometric/')) return true;
  // ARB parts are generator inputs. The merged ARBs and generated Dart are scanned.
  if (path.startsWith('lib/l10n/parts/')) return true;
  // Dev probe programs are alternate entrypoints that the Android release does not compile.
  if (path.startsWith('lib/dev/')) return true;
  // Android does not register these companion/pet channels or host their old components.
  if (path.contains('/dsh_app/pet/') || path.contains('/dsh_app/companion/')) return true;
  // The market is a disabled tab inside the otherwise active Plugins area.
  if (path == 'lib/ui/plugins/market_tab.dart') return true;
  return false;
}

const _marketBrandExceptions = {
  'https://go.dshtui.com/market/index.json': 'Official index used by the disabled officialMarketProvider.',
  'https://dl.dshtui.com/market/': 'Official market mirror reached only through officialMarketFetcherProvider.',
  'https://go.dshtui.com/market/': 'Official market mirror reached only through officialMarketFetcherProvider.',
  'go.dshtui.com': 'Empty official catalog title returned by the disabled market pipeline.',
};

bool _permitted(String path, String value, RegExpMatch hit) {
  if (path == 'lib/state/plugins/plugin_market.dart' &&
      !ProductFeatures.pluginMarket &&
      _marketBrandExceptions.containsKey(value)) {
    return true;
  }
  // The app's About page links to its corresponding AGPL source.
  if (path == 'lib/state/app_info.dart' && value == _creditLink) return true;
  // The About page keeps the upstream project linked, as AGPL-3.0 attribution asks.
  if (path == 'lib/ui/settings/about_page.dart' && value == 'https://github.com/ccch1mneyyy/dsh-go') return true;
  // Old share-code links are decoded locally using this historical landing origin.
  if (path == 'lib/share_code/share_link.dart' && value == 'https://ccch1mneyyy.github.io/dsh-go/share/') return true;
  // This parses historic release filenames without changing the update checks.
  if (path == 'lib/update/release.dart' && value == r'^dsh-go-(.+)-(arm64|x64)\.apk$') return true;
  // This seed preserves previously assigned profile colours.
  if (path == 'lib/ui/share_code/share_code_widgets.dart' && value == 'dsh-go profile') return true;
  // The standalone checker passes the installed workspace directory basename.
  if (path == 'assets/skills/dsh-go-ui/check.mjs' &&
      (value.contains("'dsh-go', 'ui.json'") || value.contains('/dsh-go/ui.json'))) {
    return true;
  }
  // Both generated locale getters contain the About page's fork attribution.
  if (((path.startsWith('lib/l10n/gen/app_localizations_') && path.endsWith('.dart')) ||
          path == 'lib/l10n/app_en.arb' ||
          path == 'lib/l10n/app_zh.arb') &&
      (value == 'Modified from DSH Go by ccch1mneyyy under AGPL-3.0.' ||
          value == '基于 ccch1mneyyy 的 DSH Go 修改，沿用 AGPL-3.0。')) {
    return true;
  }
  return _internalTokens.allMatches(value).any((token) => token.start <= hit.start && token.end >= hit.end);
}

typedef _ScannedString = ({String value, int offset, StringLiteral? literal});

Iterable<_ScannedString> _strings(
  String path,
  String source,
  CompilationUnit? unit, {
  bool combineInterpolated = false,
}) sync* {
  if (unit != null) {
    final visitor = _DartStrings(combineInterpolated: combineInterpolated);
    unit.accept(visitor);
    yield* visitor.strings;
  } else if (path.endsWith('.kt')) {
    for (final token in _kotlinTokens.allMatches(source)) {
      final value = token.group(0)!;
      if (value.startsWith('"')) yield (value: value, offset: token.start, literal: null);
    }
  } else if (path.endsWith('.arb')) {
    final values = jsonDecode(source) as Map<String, dynamic>;
    for (final MapEntry(:key, :value) in values.entries) {
      if (!key.startsWith('@') && value is String) {
        yield (value: value, offset: source.indexOf(jsonEncode(key)), literal: null);
      }
    }
  } else {
    var offset = 0;
    final content = path.endsWith('.xml') ? _withoutXmlComments(source) : source;
    for (final line in content.split('\n')) {
      yield (value: line, offset: offset, literal: null);
      offset += line.length + 1;
    }
  }
}

class _DartStrings extends RecursiveAstVisitor<void> {
  _DartStrings({required this.combineInterpolated});

  final bool combineInterpolated;
  final strings = <_ScannedString>[];

  void _add(StringLiteral node, int offset) {
    strings.add((value: _literalText(node), offset: offset, literal: node));
  }

  String _literalText(StringLiteral node) => switch (node) {
    SimpleStringLiteral(:final value) => value,
    AdjacentStrings(:final strings) => strings.map(_literalText).join(),
    StringInterpolation(:final elements) =>
      elements.map((element) => element is InterpolationString ? element.value : ' ').join(),
  };

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    _add(node, node.contentsOffset);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    if (combineInterpolated) _add(node, node.offset);
    super.visitStringInterpolation(node);
  }

  @override
  void visitInterpolationString(InterpolationString node) {
    if (!combineInterpolated) strings.add((value: node.value, offset: node.offset, literal: null));
  }

  @override
  void visitAdjacentStrings(AdjacentStrings node) {
    if (!combineInterpolated && node.stringValue == null) {
      super.visitAdjacentStrings(node);
      return;
    }
    _add(node, node.offset);
    for (final string in node.strings.whereType<StringInterpolation>()) {
      for (final element in string.elements.whereType<InterpolationExpression>()) {
        element.expression.accept(this);
      }
    }
  }
}

// Phase one ships Android only. iOS and HarmonyOS native
// resources are outside this audit. The replay viewer inputs are compiled into
// lib/share_code/replay_viewer.g.dart by tool/make_replay_viewer.py.
Iterable<({File file, String path})> _shippedFiles() sync* {
  final root = Directory.current;
  for (final folder in ['assets', 'lib', 'android/app/src/main', 'shaders']) {
    for (final file in Directory('$folder/').listSync(recursive: true, followLinks: false).whereType<File>()) {
      final path = file.absolute.path.substring(root.path.length + 1).replaceAll('\\', '/');
      yield (file: file, path: path);
    }
  }
  // guide_sync.py flattens the Markdown sources into assets/skills/dsh-go-guide.
  for (final file in Directory('../docs/guide').listSync(recursive: true, followLinks: false).whereType<File>()) {
    final path = file.path.replaceAll('\\', '/').substring(3);
    if (path.endsWith('.md') && !path.split('/').last.startsWith('._')) yield (file: file, path: path);
  }
  // Gradle packages the loose runtime assets from the selected ABI. The
  // checked-in bridge preset is also copied into the compressed engine rootfs.
  for (final abi in ['arm64-v8a', 'x86_64']) {
    final assets = Directory('../runtime/out/$abi/assets');
    if (!assets.existsSync()) continue;
    for (final file in assets.listSync(recursive: true, followLinks: false).whereType<File>()) {
      yield (file: file, path: file.path.replaceAll('\\', '/').substring(3));
    }
  }
  const preset = 'runtime/bridge/dsh-go-bridge/lib/companion/full-persona.js';
  yield (file: File('../$preset'), path: preset);
  for (final name in ['viewer.js', 'viewer.css', 'viewer.html']) {
    final path = 'site/share/$name';
    yield (file: File('../$path'), path: path);
  }
}

// These formats carry pixels, fonts or model weights.
final _binary = RegExp(
  r'\.(png|webp|jpe?g|gif|ico|ttf|otf|woff2?|onnx|so|zip|gz|xz|zst|jar|bin)$',
  caseSensitive: false,
);
final _bareDsh = RegExp(r'(?<![\w./-])DSH(?![\w/-]|\.\w| Remote\b| Go\b)');
// The two named products have separate brand and relay checks. Word boundaries
// leave protocol identifiers such as DSH_UI_TRACE and DSHA outside this scan.
final _dartBareDsh = RegExp(r'(?<!\w)DSH(?!\w|\s+(?:Remote|Go)\b)');
final _dartRelayName = RegExp(r'\bDSH\s+Remote\b', caseSensitive: false);
// Match adjacent copy even when the complete string has an engine hash.
final _appContextDsh = RegExp(
  r"(?<![\w./-])DSH(?:['’]s)?[\s*_`」”）)]*(?:设置|菜单|应用|手机版|[里中]选择|通知|本机\s*App\b|"
  r"\b(?:settings|menu|(?:mobile\s+)?app|notifications?)\b)|"
  r"(?:(?<![\w-])in\b|设置|菜单|应用|手机版|[里中]选择|通知|本机\s*App)[\s*_`「“（(]*"
  r"DSH(?![\w/-]|\.\w|\s+(?:Web|engine|on|Remote|Go)\b|\s*网页版)",
  caseSensitive: false,
);
// This slot belongs to the engine's UI schema.
bool _appContextException(String path, String value, String? key) =>
    path == 'lib/l10n/app_en.arb' &&
    key == 'shellConfigUnknownSlot' &&
    value.trimRight() == 'This slot isn’t in DSH yet, kept for later';

String _bareEngineKey(String path, String value, {String? key}) {
  final scope = path.startsWith('docs/guide/')
      ? 'assets/skills/dsh-go-guide/${path.substring('docs/guide/'.length).replaceAll('/', '-')}'
      : path;
  final digest = sha256.convert(utf8.encode(value.trimRight())).toString();
  return key == null ? '$scope:$digest' : '$scope:$key:$digest';
}

String _withoutXmlComments(String source) => source.replaceAllMapped(
  RegExp(r'<!--[\s\S]*?-->'),
  (comment) => comment.group(0)!.replaceAll(RegExp(r'[^\r\n]'), ' '),
);

final _xmlStrings = RegExp(r'<(?:string|item)\b[^>]*>([\s\S]*?)</(?:string|item)>');
final _closedWords = RegExp(
  r'伙伴|陪伴|小屋|桌宠|宠物|论坛|(?:插件(?:的)?|扩展(?:的)?|官方)\s*市场|创意工坊|中继(?!续)|托管分享|'
  r'\bRemote\s*(?:插件|账号|服务器|电脑|设备|扫码|主机配对|配对|设置)|DSH\s+Remote|'
  r'\bRemote\s+(?:plugins?|accounts?|servers?|computers?|pairings?|devices?|settings)\b|^Remote host$|'
  r'(?<![\w-])(?:companions?|pets?|forums?|marketplaces?|markets?|workshops?|relays?|hosted\s+shar(?:e|es|ing))(?![\w-])',
  caseSensitive: false,
);

// The capitalized relay label is distinct from generic remote hosts (including SSH).
final _remoteHostsLabel = RegExp(r'\bRemote [Hh]osts\b');
bool _hasClosedWords(String value) => _closedWords.hasMatch(value) || _remoteHostsLabel.hasMatch(value);

int _line(String source, int offset) => '\n'.allMatches(source.substring(0, offset.clamp(0, source.length))).length + 1;

class _Identifiers extends RecursiveAstVisitor<void> {
  _Identifiers(this.names);

  final Set<String> names;
  final references = <SimpleIdentifier>[];
  final backupConstructors = <AstNode>[];

  @override
  void visitConstructorName(ConstructorName node) {
    if (node.type.name.lexeme == 'SessionBackupPage') backupConstructors.add(node);
    super.visitConstructorName(node);
  }

  @override
  void visitConstructorReference(ConstructorReference node) {
    if (node.constructorName.type.name.lexeme == 'SessionBackupPage') backupConstructors.add(node);
    super.visitConstructorReference(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'SessionBackupPage') backupConstructors.add(node);
    super.visitMethodInvocation(node);
  }

  @override
  void visitComment(Comment node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (names.contains(node.name) && !node.inDeclarationContext() && node.parent is! Combinator) references.add(node);
  }
}

void main() {
  late List<String> brandHits;
  late List<String> bareHits;
  late List<String> appContextHits;
  late List<String> kotlinBareHits;
  final usedKotlinExceptions = <String>{};
  late List<String> dartBareHits;
  final usedDartExceptions = <String>{};
  late List<String> dartRelayHits;
  late List<String> closedHits;
  late List<String> upstreamUses;
  late List<String> guardHits;
  late List<String> backupHits;

  setUpAll(() async {
    brandHits = [];
    bareHits = [];
    appContextHits = [];
    kotlinBareHits = [];
    dartBareHits = [];
    dartRelayHits = [];
    closedHits = [];
    upstreamUses = [];
    guardHits = [];
    backupHits = [];
    final sources = {
      for (final (:file, :path) in _shippedFiles())
        if (!_binary.hasMatch(path)) path: file.readAsStringSync(),
    };
    final creditUrls = <String>{'projectSource', 'authorGithubUrl', 'authorXUrl', 'authorBilibiliUrl'};
    final guarded = {
      for (final entry in closedTranslations.entries)
        for (final key in entry.value) key: entry.key,
    };
    final names = {
      ...guarded.keys,
      ...creditUrls,
      'SessionBackupPage',
      'remoteSessionBackup',
      'officialMarketFetcherProvider',
    };
    // Detect new declarations using the known upstream hosts, including new
    // constant names, before walking any call sites.
    for (final MapEntry(:key, :value) in sources.entries) {
      if (!key.endsWith('.dart')) continue;
      for (final match in _constString.allMatches(value)) {
        if (_creditUrl.hasMatch(match.group(2)!)) {
          final identifier = match.group(1)!;
          creditUrls.add(identifier);
          names.add(identifier);
        }
      }
    }
    final units = {
      for (final MapEntry(:key, :value) in sources.entries)
        if (key.endsWith('.dart')) key: parseString(content: value, path: key, throwIfDiagnostics: false).unit,
    };
    // Resolve files containing gate references so an unrelated class with the
    // same name, a shadowed declaration or a different import cannot prove a gate.
    final lib = Directory('lib').absolute.path;
    // In flutter_test the executable is flutter_tester, outside the Dart SDK.
    final config = File('.dart_tool/package_config.json').absolute;
    final packages = (jsonDecode(config.readAsStringSync()) as Map<String, dynamic>)['packages'] as List<dynamic>;
    final flutter = packages.cast<Map<String, dynamic>>().singleWhere((entry) => entry['name'] == 'flutter');
    final flutterRoot = config.uri.resolve(flutter['rootUri'] as String);
    final sdk = Uri.parse('${flutterRoot.toString().replaceFirst(RegExp(r'/$'), '')}/')
        .resolve('../../bin/cache/dart-sdk')
        .toFilePath();
    final contexts = AnalysisContextCollection(includedPaths: [lib], sdkPath: sdk);
    addTearDown(contexts.dispose);
    for (final path in units.keys.toList()) {
      if (!path.startsWith('lib/') || !sources[path]!.contains('ProductFeatures')) continue;
      final absolute = File.fromUri(Directory.current.uri.resolve(path)).path;
      final result = await contexts.contextFor(absolute).currentSession.getResolvedUnit(absolute);
      if (result is ResolvedUnitResult) units[path] = result.unit;
    }
    final workshopRequiresMarket = workshopUsesMarketGate(units['lib/state/product_features.dart']!);
    final uses = FeatureUseIndex(
      {
        for (final entry in units.entries)
          if (entry.key.startsWith('lib/') && !entry.key.startsWith('lib/l10n/gen/')) entry.key: entry.value,
      },
      closedDirectories: {
        for (final path in _closedDirectories.keys.where((path) => path.startsWith('lib/')))
          path: switch (path) {
            'lib/remote/relay/' => 'relay',
            'lib/share_hosted/' || 'lib/ui/share_hosted/' => 'hostedSharing',
            _ => path.split('/').where((part) => part.isNotEmpty).last,
          },
      },
      workshopRequiresMarket: workshopRequiresMarket,
    );
    for (final MapEntry(key: path, value: source) in sources.entries) {
      final isDart = path.endsWith('.dart');
      final unit = units[path];
      if (unit != null && !path.startsWith('lib/l10n/gen/') && !path.startsWith('lib/dev/')) {
        final visitor = _Identifiers(names);
        unit.accept(visitor);
        for (final node in visitor.references) {
          if (creditUrls.contains(node.name) && path != 'lib/ui/settings/about_page.dart') {
            upstreamUses.add('$path:${_line(source, node.offset)}: ${node.name}');
          }
          if (node.name == 'officialMarketFetcherProvider' && !uses.isGuarded(node, 'pluginMarket')) {
            upstreamUses.add('$path:${_line(source, node.offset)}: official market fetch requires pluginMarket');
          }
          final permission = guarded[node.name];
          if (permission != null && !uses.isGuarded(node, permission)) {
            guardHits.add('$path:${_line(source, node.offset)}: ${node.name} requires $permission');
          }
          if (node.name == 'remoteSessionBackup' &&
              !insideFeatureGate(node, 'relay', workshopRequiresMarket: workshopRequiresMarket)) {
            backupHits.add('$path:${_line(source, node.offset)}: ${node.name} requires relay');
          }
        }
        for (final node in visitor.backupConstructors) {
          if (!insideFeatureGate(node, 'relay', workshopRequiresMarket: workshopRequiresMarket)) {
            backupHits.add('$path:${_line(source, node.offset)}: SessionBackupPage requires relay');
          }
        }
      }
      // Scan even the closed bundled skills and native source directories.
      final isGuideOrSkill = path.startsWith('docs/guide/') || path.startsWith('assets/skills/');
      final isKotlin = path.endsWith('.kt') && path.startsWith('android/app/src/main/');
      final isArb = path == 'lib/l10n/app_zh.arb' || path == 'lib/l10n/app_en.arb';
      final isValues = RegExp(r'/res/values[^/]*/[^/]+\.xml$').hasMatch(path);
      final isDartSource = isDart && path.startsWith('lib/') && !path.startsWith('lib/l10n/gen/');
      final skipFile = _skipFile(path);
      void scanBare(String value, String location, {String? key}) {
        if (_appContextDsh.hasMatch(value) && !_appContextException(path, value, key)) {
          appContextHits.add('$location: ${jsonEncode(value)}');
        }
        if (!_bareDsh.hasMatch(value)) return;
        if (isKotlin) {
          const prefix = 'android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/';
          final relativePath = path.startsWith(prefix) ? path.substring(prefix.length) : path;
          final hash = sha256.convert(utf8.encode(value.trimRight().replaceAll('\r\n', '\n')));
          final exception = '$relativePath:$hash';
          if (kotlinBareDshExceptions.containsKey(exception)) {
            usedKotlinExceptions.add(exception);
          } else {
            kotlinBareHits.add('$location: ${jsonEncode(value)}');
          }
        } else if (!bareDshExceptions.containsKey(_bareEngineKey(path, value, key: key))) {
          bareHits.add('$location: ${jsonEncode(value)}');
        }
      }

      if (isGuideOrSkill || isKotlin || isValues) {
        final values = isValues
            ? _xmlStrings
                  .allMatches(_withoutXmlComments(source))
                  .map((match) => (value: match.group(1)!, offset: match.start))
            : isKotlin
            ? kotlinStrings(source)
            : _strings(path, source, unit).map((entry) => (value: entry.value, offset: entry.offset));
        for (final (:value, :offset) in values) {
          final location = '$path:${_line(source, offset)}';
          scanBare(value, location);
        }
      }
      if (isDartSource) {
        final inClosedDirectory = _closedDirectories.keys.any(path.startsWith);
        for (final (:value, :offset, :literal) in _strings(path, source, unit, combineInterpolated: true)) {
          if (_dartRelayName.hasMatch(value) && !uses.isGuarded(literal!, 'relay')) {
            dartRelayHits.add('$path:${_line(source, offset)}: ${jsonEncode(value)}');
          }
          if (_appContextDsh.hasMatch(value)) {
            appContextHits.add('$path:${_line(source, offset)}: ${jsonEncode(value)}');
          }
          // Existing feature-owned directories stay out of the bare brand audit.
          if (inClosedDirectory) continue;
          if (!_dartBareDsh.hasMatch(value)) continue;
          final exception = '$path:${sha256.convert(utf8.encode(value.trimRight().replaceAll('\r\n', '\n')))}';
          if (dartBareDshExceptions.containsKey(exception)) {
            usedDartExceptions.add(exception);
          } else {
            dartBareHits.add('$path:${_line(source, offset)}: ${jsonEncode(value)}');
          }
        }
      }
      if (skipFile) continue;
      if (isArb) {
        final messages = jsonDecode(source) as Map<String, dynamic>;
        for (final MapEntry(:key, :value) in messages.entries) {
          if (key.startsWith('@') || value is! String) continue;
          if (_hasClosedWords(value) && !guarded.containsKey(key) && !_arbVocabularyException(key, value)) {
            closedHits.add('$path: $key: $value');
          }
          scanBare(value, '$path: $key', key: key);
        }
      }
      final isAsset = path.startsWith('assets/') || path.startsWith('android/app/src/main/assets/');
      final scanVocabulary =
          (isAsset ||
          isValues ||
          path.startsWith('docs/guide/') ||
          (isDart && !path.startsWith('lib/l10n/gen/')) ||
          path.endsWith('.kt'));
      for (final (:value, :offset, literal: _) in _strings(path, source, unit)) {
        if (scanVocabulary &&
            _hasClosedWords(isDartSource ? value.replaceAll(_dartRelayName, '') : value) &&
            !_protocolVocabulary(path, value) &&
            !_closedNativeResource(path, value, sources)) {
          closedHits.add('$path:${_line(source, offset)}: ${jsonEncode(value)}');
        }
        for (final hit in _brand.allMatches(value)) {
          if (!_permitted(path, value, hit) && !_closedNativeResource(path, value, sources)) {
            brandHits.add('$path:${_line(source, offset)}: ${hit.group(0)}');
          }
        }
      }
    }
    for (final hits in [
      brandHits,
      bareHits,
      appContextHits,
      kotlinBareHits,
      dartBareHits,
      dartRelayHits,
      closedHits,
      upstreamUses,
      guardHits,
      backupHits,
    ]) {
      hits.sort();
    }
  });

  for (final locale in ['zh', 'en']) {
    test('$locale About preserves upstream AGPL attribution', () {
      final arb = jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;
      expect(arb[_forkNotice], allOf(contains('DSH Go'), contains('AGPL-3.0')));
    });
  }

  test('public tracked files omit the internal brand', () {
    // Split the search term so the tracked source also passes its own scan.
    const internalBrand = 'pan' 'dao';
    // Flutter runs these tests from app/, directly below the checkout marker
    // (a file for a linked worktree, a directory for an ordinary checkout).
    if (FileSystemEntity.typeSync('${Directory.current.parent.path}/.git') == FileSystemEntityType.notFound) {
      markTestSkipped('The tracked-file scan requires a Git checkout.');
      return;
    }
    final root = Process.runSync('git', ['rev-parse', '--show-toplevel']);
    expect(root.exitCode, 0, reason: root.stderr.toString());
    final result = Process.runSync(
      'git',
      ['grep', '-a', '-i', '-F', '-l', internalBrand, '--', '.'],
      workingDirectory: root.stdout.toString().trim(),
    );
    expect(result.exitCode, 1, reason: '${result.stdout}${result.stderr}');
  });

  test('shipped Android text contains no unapproved upstream brand', () {
    _expectNoHits(brandHits);
  });

  test('unconstructed components only qualify inside their closed feature directory', () {
    const source = 'class Orphan { const Orphan(); void build() { closedText(); } }';
    for (final (path, content) in [
      ('lib/open/orphan.dart', source),
      ('lib/companion/orphan.dart', source),
      ('lib/open/part.dart', "part of '../companion/owner.dart'; $source"),
    ]) {
      final unit = parseString(content: content).unit;
      final refs = _Identifiers({'closedText'});
      unit.accept(refs);
      final index = FeatureUseIndex(
        {path: unit},
        closedDirectories: {'lib/companion/': 'companion'},
        workshopRequiresMarket: true,
      );
      expect(index.isGuarded(refs.references.single, 'companion'), path.startsWith('lib/companion/'));
    }
    final fake = parseString(content: 'void main() { if (ProductFeatures.relay) closedText(); }').unit;
    final refs = _Identifiers({'closedText'});
    fake.accept(refs);
    expect(insideFeatureGate(refs.references.single, 'relay', workshopRequiresMarket: true), isFalse);
  });

  test('closed translations are structurally protected by their feature gate', () {
    _expectNoHits(guardHits);
  });

  test('session backup entry points require the relay gate', () {
    _expectNoHits(backupHits);
  });

  test('legacy companion WebView and prompts are absent from bundled assets', () {
    final assets = File('pubspec.yaml').readAsStringSync();
    expect(assets, isNot(contains('assets/companion/')));
  });

  test('upstream credit URL constants are used only on About', () {
    _expectNoHits(upstreamUses);
  });

  test('Android display resources use the app name in place of bare DSH', () {
    _expectNoHits(bareHits);
  });

  test('app-context DSH detects app names and preserves engine phrases', () {
    for (final copy in [
      'DSH 设置',
      'DSH 菜单',
      'DSH App',
      'DSH 应用',
      'DSH 手机版',
      '在 DSH 里选择',
      '在 DSH 中选择',
      'DSH 通知',
      'DSH 本机 App',
      'DSH settings',
      'open the DSH menu',
      'DSH mobile app',
      'chosen in DSH',
      'DSH notifications',
    ]) {
      expect(_appContextDsh.hasMatch(copy), isTrue, reason: copy);
    }
    for (final copy in ['DSH Web', 'in DSH Web', 'DSH engine', 'in DSH engine', 'DSH on {host}', 'in DSH on {host}']) {
      expect(_appContextDsh.hasMatch(copy), isFalse, reason: copy);
    }
  });

  test('bare DSH cannot name the app even with an engine hash', () {
    _expectNoHits(appContextHits);
  });

  test('Kotlin scan finds strings inside templates and skips nested comments', () {
    const source = r'''/* "DSH settings" /* nested */ "DSH menu" */
val regular = "D\u0053H App ${select("chosen in DSH")}"
val raw = """DSH Web ${select("DSH notifications")}"""
''';
    expect(kotlinStrings(source).map((literal) => literal.value), [
      'chosen in DSH',
      'DSH App  ',
      'DSH notifications',
      'DSH Web  ',
    ]);
  });

  test('all Android Kotlin string literals use reviewed DSH names', () {
    _expectNoHits(kotlinBareHits);
    expect(usedKotlinExceptions, unorderedEquals(kotlinBareDshExceptions.keys));
  });

  test('all app Dart string literals use reviewed DSH names', () {
    _expectNoHits(dartBareHits);
    expect(usedDartExceptions, unorderedEquals(dartBareDshExceptions.keys));
  });

  test('Dart branding scan includes adjacent text and strings inside interpolation', () {
    const source = r"""
// 'DSH menu'
const label = 'D' 'SH';
final upgrade = 'DSH ${version("DSH update")}';
final connection = 'DSH ${host()}' ' Remote';
const key = 'DSH_UI_TRACE';
const errorCode = 'DSH_WEB_NOT_READY';
const prefix = 'DSH_MEDIA_';
const license = 'DSHA';
""";
    final unit = parseString(content: source).unit;
    final strings = _strings('lib/example.dart', source, unit, combineInterpolated: true).map((entry) => entry.value);
    expect(strings.where(_dartBareDsh.hasMatch), ['DSH', 'DSH  ', 'DSH update']);
    expect(strings.where(_dartRelayName.hasMatch), ['DSH   Remote']);
  });

  test('Dart DSH Remote labels require the relay gate', () {
    _expectNoHits(dartRelayHits);
  });

  test('phase-one feature flags are closed', () {
    expect([
      ProductFeatures.companion,
      ProductFeatures.pets,
      ProductFeatures.forum,
      ProductFeatures.pluginMarket,
      ProductFeatures.relay,
      ProductFeatures.hostedSharing,
      ProductFeatures.workshop(Uri.https('example.invalid')),
    ], everyElement(isFalse));
  });

  test('shipped guides, active translations and code avoid closed-feature language', () {
    _expectNoHits(closedHits);
  });
}

// The app's original project and author URLs. The separate relay service
// retains its own attribution on its closed settings card.
final _creditUrl = RegExp(
  r'https?://(?:github\.com/ccch1mneyyy(?:/dsh-go(?=[/#?\x22\x27]|$)|(?=[?#\x22\x27]|$))|x\.com/cccch1mneyyyy|b23\.tv/9WBns6Y)',
);
final _constString = RegExp(r'\bconst\s+(?:String\s+)?(\w+)\s*=\s*([^;\r\n]+)');

// Exact non-display tokens plus copy whose only call site is feature-gated.
// Phone entries preserve Android package IDs and MCP bridge wire names.
// Workshop state entries are schema, storage and endpoint keys used by the null-origin backend.
// UI-config, native icon and SDK schema entries preserve supported field/icon IDs.
// Relay, companion and workshop display literals are reached by their respective gated routes.
const _vocabularyTokens = <String, Set<String>>{
  // Required MIT attribution for the relay library.
  'assets/licenses/ds-harness-remote-LICENSE.txt': {'Copyright (c) 2026 DSH Remote contributors'},
  // The method channel denies the retired scanner and never opens it.
  'android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/MainActivity.kt': {'"Remote pairing is disabled"'},
  // Local phone-side MCP transport, independent of the retired Remote relay.
  'android/app/src/main/assets/phone/skills.mjs': {
    "// Reuse the launch's authenticated relay. A failed request is never replayed; a later",
    "    const child = spawn(process.execPath, [hostPath('/opt/dsh-app/phone/relay.cjs'),",
  },
  // The model account login bridge's relay is unrelated to Remote.
  'assets/engine/auth/bridge.mjs': {
    "  /** A notice from pi-ai's login (via llm-pi-ai's relay): a page to open, a device code, or progress. */",
  },
  // Apple's hardware pairing record is independent of the relay.
  'docs/guide/SKILL.md': {
    "Platform check: determine Android versus iOS before giving setup advice. On iOS read 04-phone-control and 03-engine-hosts: CoreDevice capability checks, optional XCTest, Remote Pairing and actual PiP state govern behavior. Android accessibility/background:true/ADB/Shizuku instructions do not apply. A successful connection is not proof of input support; never replay an uncertain action through another backend.",
  },
  'assets/skills/dsh-go-guide/SKILL.md': {
    "Platform check: determine Android versus iOS before giving setup advice. On iOS read 04-phone-control and 03-engine-hosts: CoreDevice capability checks, optional XCTest, Remote Pairing and actual PiP state govern behavior. Android accessibility/background:true/ADB/Shizuku instructions do not apply. A successful connection is not proof of input support; never replay an uncertain action through another backend.",
  },
  // Third-party WebRTC redistribution notice.
  'assets/licenses/webrtc-150.7871.04.md': {"Copyright (c) 2009-2011, Code Aurora Forum. All rights reserved."},
  // Apple DeviceLink uses Remote Pairing as the name of its USB file format.
  'docs/guide/en/04-phone-control.md': {
    "2. Import a Remote Pairing file under the local connection settings. If an older build left a file, migrate it and choose whether to remember it on this phone or use it once. Without a file, first generate one over USB using a computer; a normal USB trust record or Apple ID is not a substitute. See the pairing guide.",
  },
  'assets/skills/dsh-go-guide/en-04-phone-control.md': {
    "2. Import a Remote Pairing file under the local connection settings. If an older build left a file, migrate it and choose whether to remember it on this phone or use it once. Without a file, first generate one over USB using a computer; a normal USB trust record or Apple ID is not a substitute. See the pairing guide.",
  },
  'docs/guide/zh/04-phone-control.md': {
    "2. 在本机连接里导入 Remote Pairing 配对文件。旧版已有文件时点迁移，再由你选择记住在这台手机上或只用一次。没有文件时，需要先用电脑通过 USB 生成；普通 USB 信任记录和 Apple ID 不能代替它。参见配对说明。",
  },
  'assets/skills/dsh-go-guide/zh-04-phone-control.md': {
    "2. 在本机连接里导入 Remote Pairing 配对文件。旧版已有文件时点迁移，再由你选择记住在这台手机上或只用一次。没有文件时，需要先用电脑通过 USB 生成；普通 USB 信任记录和 Apple ID 不能代替它。参见配对说明。",
  },
  "android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/CompanionPhoneBridge.kt": {
    "\"An exact companion run is required\"",
    "\"companion:\"",
  },
  "android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneControl.kt": {
    "\"com.coolapk.market\"",
    "\"com.heytap.market\"",
    "\"com.oppo.market\"",
    "\"com.xiaomi.market\"",
    "\"zte.com.market\"",
  },
  "android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneGuest.kt": {
    "\"\$GUEST_DIR/relay.cjs\"",
    "\"relay.cjs\"",
  },
  "android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhonePrompts.kt": {"\"companion:\""},
  "assets/skills/dsh-go-plugin/kit-schema-view.schema.json": {
    "            \"forum\", \"feedback\", \"wechat\", \"qq\", \"telegram\", \"discord\", \"phone\", \"computer\", \"cloud\",",
    "            \"server\", \"power\", \"restart\", \"retry\", \"theme\", \"color\", \"text-size\", \"pet\", \"featured\", \"badge\",",
  },
  "assets/skills/dsh-go-ui/SKILL.md": {
    "| `pet` | `id`、`position`（`top-left` / `top-right` / `bottom-left` / `bottom-right`）、`quiet`（布尔）。当前只校验，不改变界面 |",
    "| `pet` | 只校验，尚未接线 |",
  },
  "assets/skills/dsh-go-ui/check.mjs": {
    "        pet(v, p);",
    "      case 'pet':",
    "    if (any) entry('pet', p);",
    "  function pet(v, p) {",
  },
  "assets/skills/dsh-go-ui/schema.json": {"    \"pet\": {"},
  "lib/links/launcher_entries.dart": {"companion:"},
  "lib/plugins/native/native_icons.dart": {"forum", "pet"},
  "lib/plugins/seams/adapters/pet_adapter.dart": {"pet"},
  "lib/state/companion_agent_state.dart": {"Companion agent closed"},
  "lib/state/hosts_state.dart": {"relay"},
  "lib/state/plugins_state.dart": {"https://api.dshfind.com/market/dsh-index.json"},
  "lib/state/read_list_identity.dart": {"relay"},
  "lib/state/workshop_account_state.dart": {"workshop.github.account.v1"},
  "lib/state/workshop_auth_state.dart": {"companion", "pet"},
  "lib/state/workshop_dependencies.dart": {"/workshop", "pet"},
  "lib/state/workshop_preferences.dart": {"workshop.disclosures.v1", "workshop.pending.v1", "workshop.request_ids.v1"},
  "lib/state/workshop_publish_sources.dart": {"/companion", "/pets", "companion", "pet"},
  "lib/state/workshop_publish_state.dart": {"companion", "pet"},
  "lib/tavern/tavern_live2d.dart": {"/companion/pack"},
  "lib/ui/common/risk_notice.dart": {"pets.overlay-permission"},
  "lib/ui/community/community_widgets.dart": {"forum"},
  "lib/ui/remote/network_details_sheet.dart": {"DSH Remote"},
  "lib/ui/remote/remote_screen.dart": {"DSH Remote"},
  "lib/ui/settings/appearance/theme_packs_section.dart": {"Theme Workshop", "主题创意工坊"},
  "lib/ui/settings/index/spots.dart": {"workshop"},
  "lib/ui_config/ui_config_labels.dart": {"pet"},
  "lib/ui_config/ui_config_model.dart": {"pet"},
  "lib/ui_config/ui_config_parser.dart": {"pet"},
  "lib/ui_config/ui_config_schema.dart": {"pet"},
};

// Exact snapshots of the SDK icon enumeration and two local MCP socket bridge payloads.
// Relay in the latter names the local stdio bridge, independent of DSH Remote.
const _protocolPayloads = <String, Set<String>>{
  "android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneGuest.kt": {
    "af70bb89da0daaed0c91bc87da953ed07c280f748bb1c3d526e896ff31302404",
    "8ee733c80a80153e052e9dad37e9622a8704034962fb2f1057629a96d4cd37ad",
  },
  "assets/skills/dsh-go-plugin/SKILL.md": {"cc03a29a5b0e0d2869624a8ae63b49365b00a0ff9e700c4fa3bd1b2f908c723a"},
};

bool _arbVocabularyException(String key, String value) => switch ((key, value)) {
  // Settings label shared by SSH and other hosts.
  ('commonRemoteHost', 'Remote host') || ('commonRemoteHost', '远程主机') => true,
  // Apple's local USB/DeviceLink record. It is independent of the relay.
  ('iosPhoneLinkErrorPairingInvalid', "This file isn't a usable remote pairing record.") ||
  ('iosPhoneLinkPairingHint', 'A remote pairing file (.plist) made on a Mac or Windows computer') => true,
  _ => false,
};

bool _closedNativeResource(String path, String value, Map<String, String> sources) {
  if (!path.startsWith('android/app/src/main/res/')) return false;
  final manifest = sources['android/app/src/main/AndroidManifest.xml']!;
  if (path.endsWith('/companion_widget_strings.xml')) {
    return !manifest.contains('CompanionWidgetProvider') &&
        RegExp(r'^\s*<string name="companion_widget_').hasMatch(value);
  }
  if (path.endsWith('/companion_assistant_strings.xml')) {
    return !manifest.contains('CompanionAssistantService') &&
        RegExp(r'^\s*<string name="companion_assistant_').hasMatch(value);
  }
  if (path.endsWith('/i18n_strings.xml')) {
    return !manifest.contains('PetOverlayService') &&
        RegExp(
          r'^\s*<string name="pet_(?:settings|channel|running|window_title|label|open_channel|'
          r'wheel_settings|companion_room|wheel_room|companion_unwatched)"',
        ).hasMatch(value);
  }
  return false;
}

bool _protocolVocabulary(String path, String value) {
  // Package and relative Dart imports carry directory names, not UI copy.
  if (path.endsWith('.dart') && RegExp(r'^(?:package:|\.\.?/|[a-z_]+/).+\.dart$').hasMatch(value)) return true;
  final normalized = value.replaceAll('\r\n', '\n').trimRight();
  if (path == 'lib/state/plugins/plugin_market.dart' &&
      !ProductFeatures.pluginMarket &&
      (_marketBrandExceptions.containsKey(normalized) || normalized == 'market.official')) {
    return true;
  }
  if (_vocabularyTokens[path]?.contains(normalized) ?? false) return true;
  final payloads = _protocolPayloads[path];
  return payloads != null && payloads.contains(sha256.convert(utf8.encode(normalized)).toString());
}

void _expectNoHits(List<String> hits) {
  if (hits.isNotEmpty) fail('${hits.length} hits\n${hits.join('\n')}');
}
