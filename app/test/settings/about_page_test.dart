import 'dart:ui' show SemanticsAction;

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/star_prompt.dart';
import 'package:dsh_app/state/update_state.dart';
import 'package:dsh_app/ui/settings/about_page.dart';
import 'package:dsh_app/ui/settings/settings_widgets.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:dsh_app/update/version.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_fonts.dart';

class _FixedUpdate extends AppUpdateController {
  @override
  AppUpdateState build() => const AppUpdateState(current: AppVersion(1, 0, 2, build: 42));
}

class _StarStore implements StarPromptStore {
  final writes = <StarPromptRecord>[];

  @override
  Future<StarPromptRecord?> read() async => const StarPromptRecord();

  @override
  Future<void> write(StarPromptRecord record) async => writes.add(record);
}

const _sourceKey = 'about-source';
const _sourceUrl = 'https://github.com/tianchaodaxing-beep/aiworld-phone';
const _retiredProfiles = ['about-author-bilibili', 'about-author-x', 'about-author-github'];

void main() {
  late List<Uri> opened;
  late _StarStore store;
  late Future<bool> Function(Uri) opener;

  setUp(() {
    opened = [];
    store = _StarStore();
    opener = (uri) async {
      opened.add(uri);
      return true;
    };
  });

  tearDown(() => AppLocale.use(AppLocale.zhCN));

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppLocale.zhCN,
    Brightness brightness = Brightness.light,
    double scale = 1,
  }) async {
    AppLocale.use(locale);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appUpdateProvider.overrideWith(_FixedUpdate.new),
          starLinkOpenerProvider.overrideWithValue((uri) => opener(uri)),
          starPromptStoreProvider.overrideWithValue(store),
          starPromptGateProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          theme: withTestFonts(buildLightTheme()),
          darkTheme: withTestFonts(buildDarkTheme()),
          themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          locale: locale,
          supportedLocales: AppLocale.supported,
          localizationsDelegates: L10n.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const AboutPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final row = find.byKey(ValueKey(key));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  for (final locale in AppLocale.supported) {
    for (final brightness in Brightness.values) {
      testWidgets('upstream attribution fits 360dp at 1.3x in $locale $brightness', (tester) async {
        await pump(tester, locale: locale, brightness: brightness, scale: 1.3);
        final english = locale == AppLocale.en;
        final authorTitle = english ? 'Original author of AIWorld Phone' : 'AI世界手机端 原作者';
        expect(find.text(authorTitle), findsOneWidget);
        expect(find.text('ccch1mneyyy'), findsOneWidget);
        expect(find.text('1.0.2 (42)'), findsOneWidget);
        expect(find.text(english ? 'Source code' : '源代码'), findsOneWidget);
        expect(find.text(lookupL10n(locale).hubAboutForkNotice), findsOneWidget);

        final source = find.byKey(const ValueKey(_sourceKey));
        final authorSection = find.byWidgetPredicate(
          (widget) => widget is SettingsSection && widget.title == authorTitle,
        );
        expect(find.descendant(of: authorSection, matching: find.text('ccch1mneyyy')), findsOneWidget);
        expect(find.descendant(of: authorSection, matching: source), findsNothing);
        await tester.ensureVisible(source);
        await tester.pumpAndSettle();
        expect(tester.getSize(source).height, greaterThanOrEqualTo(64));
        expect(tester.widget<SettingsTile>(source).onTap, isNotNull);
        expect(tester.takeException(), isNull, reason: 'No overflow in the source row');
        final disclaimer = find.text(
          english ? 'Built on DeepSeek Harness · Unofficial DeepSeek app' : '基于 DeepSeek Harness 构建 · 非 DeepSeek 官方应用',
        );
        await tester.ensureVisible(disclaimer);
        await tester.pumpAndSettle();
        expect(disclaimer.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the source link opens the project repository without a star prompt', (tester) async {
    await pump(tester);
    await tap(tester, _sourceKey);
    expect(opened.map((uri) => uri.toString()), [_sourceUrl]);
    expect(store.writes, isEmpty);
  });

  testWidgets('personal profile links and the separate project star are absent', (tester) async {
    await pump(tester);
    for (final key in _retiredProfiles) {
      expect(find.byKey(ValueKey(key)), findsNothing);
    }
    expect(find.byKey(const ValueKey('settings-star')), findsNothing);
    expect(find.byKey(const ValueKey(_sourceKey)), findsOneWidget);
    expect(opened, isEmpty);
    expect(store.writes, isEmpty);
  });

  testWidgets('no browser copies the project repository URL and reports it', (tester) async {
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    opener = (_) async => false;
    await pump(tester);
    await tap(tester, _sourceKey);
    expect(clipboard, _sourceUrl);
    expect(find.text('没能打开浏览器，网址已复制'), findsOneWidget);
    expect(store.writes, isEmpty);
  });

  testWidgets('browser and clipboard exceptions report failure without claiming a copy', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') throw PlatformException(code: 'no-clipboard');
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    opener = (_) async => throw PlatformException(code: 'no-browser');
    await pump(tester, locale: AppLocale.en);
    await tap(tester, _sourceKey);
    expect(find.text(lookupL10n(AppLocale.en).stateBrowserOpenFailed), findsOneWidget);
    expect(find.text(lookupL10n(AppLocale.en).shellBrowserUrlCopied), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('source code is announced as an actionable link', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pump(tester, locale: AppLocale.en);
      final row = find.byKey(const ValueKey(_sourceKey));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      final node = tester.getSemantics(row);
      expect(node.flagsCollection.isLink, isTrue);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('the upstream project stays linked under the original author, and opens', (tester) async {
    await pump(tester);
    expect(aboutUpstreamSource, 'https://github.com/ccch1mneyyy/dsh-go');
    final authorSection = find.byWidgetPredicate((widget) => widget is SettingsSection && widget.title == 'AI世界手机端 原作者');
    final row = find.byKey(const ValueKey('about-upstream'));
    expect(find.descendant(of: authorSection, matching: row), findsOneWidget);
    expect(find.text('github.com/ccch1mneyyy/dsh-go'), findsOneWidget);
    await tap(tester, 'about-upstream');
    expect(opened.map((uri) => uri.toString()), [aboutUpstreamSource]);
    expect(store.writes, isEmpty);
  });
}
