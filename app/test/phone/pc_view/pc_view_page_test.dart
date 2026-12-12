// 电脑 AI世界 as the page shows it: the start order (a placeholder with its
// step, never a blank WebView), the three reasons it is not connected with
// their own words, a page kept while the link retries and destroyed once the
// link closes, a failed load tried again when the link is back, a warm return
// that keeps the page and tells it to catch up, and the home's settings key.

// The platform interface is what webview_flutter itself builds on.
// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:dsh_app/l10n/gen/app_localizations_en.dart';
import 'package:dsh_app/l10n/gen/app_localizations_zh.dart';
import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/phone/pc_view/pc_desk_fit.dart';
import 'package:dsh_app/phone/pc_view/pc_view_fit.dart';
import 'package:dsh_app/phone/pc_view/pc_view_link.dart';
import 'package:dsh_app/ui/phone/pc_view_page.dart';
import 'package:dsh_app/ui/plugins/islands/island_platform.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../chat/support/harness.dart';
import '../../web/support/fake_webview.dart';
import 'pc_view_support.dart';

typedef _Link = FakePcViewLink;

const _home = 'http://127.0.0.1:40123/';
const _relayDown = '连不上中转，可能是手机没网或中转暂时不在线，会自动重试';
const _pcDown = '电脑那边没开或 AI世界 没在运行，开机后会自动接上';
const _pairAgain = '需要重新配对：在电脑桌面双击「手机配对」，再点扫码';
const _fileChannel = MethodChannel('dsh/web-files');
const _picked = ['content://documents/document/image', 'content://documents/document/file'];
const _multiple = FileSelectorParams(isCaptureEnabled: false, acceptTypes: [], mode: FileSelectorMode.openMultiple);

final _placeholder = find.byKey(const ValueKey('pc-view-placeholder'));
final _statusLine = find.byKey(const ValueKey('pc-view-status'));
final _pairLine = find.byKey(const ValueKey('pc-view-needs-pairing'));
final _slowLine = find.byKey(const ValueKey('pc-view-slow'));
final _webView = find.byKey(fakeWebViewKey);

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void _states(WidgetTester tester, List<AppLifecycleState> states) {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void _leaveApp(WidgetTester tester) =>
    _states(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);

void _comeBack(WidgetTester tester) =>
    _states(tester, [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);

class _AndroidPlatform extends FakeWebViewPlatform {
  @override
  _AndroidController get controller => controllers.single as _AndroidController;

  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) {
    final controller = _AndroidController(params);
    controllers.add(controller);
    return controller;
  }

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(PlatformWebViewCookieManagerCreationParams params) =>
      _AndroidCookies(params);
}

class _AndroidCookies extends PlatformWebViewCookieManager implements AndroidWebViewCookieManager {
  _AndroidCookies(super.params) : super.implementation();

  @override
  Future<void> setAcceptThirdPartyCookies(AndroidWebViewController controller, bool accept) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AndroidController extends FakeWebViewController implements AndroidWebViewController {
  _AndroidController(super.params);

  Future<List<String>> Function(FileSelectorParams)? onSelect;

  @override
  Future<void> setOnShowFileSelector(Future<List<String>> Function(FileSelectorParams)? callback) async {
    calls.add('setOnShowFileSelector');
    onSelect = callback;
  }

  @override
  Future<void> setAllowFileAccess(bool enabled) async => calls.add('fileAccess:$enabled');

  @override
  Future<void> setAllowContentAccess(bool enabled) async => calls.add('contentAccess:$enabled');

  @override
  Future<void> setMixedContentMode(MixedContentMode mode) async {}

  @override
  Future<void> setGeolocationEnabled(bool enabled) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeWebViewPlatform web;
  late FakeIslandPlatform islands;
  late IslandPlatform previousIslands;
  WebViewPlatform? previousWeb;

  setUp(() {
    AppLocale.use(AppLocale.zhCN);
    SharedPreferences.setMockInitialValues({});
    previousWeb = WebViewPlatform.instance;
    WebViewPlatform.instance = web = FakeWebViewPlatform();
    previousIslands = IslandPlatform.instance;
    IslandPlatform.instance = islands = FakeIslandPlatform();
  });

  tearDown(() {
    IslandPlatform.instance = previousIslands;
    final previous = previousWeb;
    if (previous != null) WebViewPlatform.instance = previous;
  });

  Future<_Link> pump(WidgetTester tester, {_Link? link, bool home = true}) async {
    usePhoneView(tester);
    final l = link ?? _Link();
    await tester.pumpWidget(testApp(PcViewPage(home: home, link: l)));
    return l;
  }

  /// Opens the page and finishes its first load.
  Future<(_Link, FakeWebViewController)> shown(WidgetTester tester) async {
    final link = await pump(tester);
    await _frames(tester);
    final controller = web.controller;
    controller.finish();
    await _frames(tester);
    expect(_placeholder, findsNothing);
    return (link, controller);
  }

  testWidgets('Android gives the whole WebView the original touch sequence', (tester) async {
    await shown(tester);
    final view = tester.widget<WebViewWidget>(find.byType(WebViewWidget));
    expect(view.gestureRecognizers.single.type, EagerGestureRecognizer);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  group('mobile desk', () {
    testWidgets('opens once on the paired origin, preserves both pages and returns to chat on Back', (tester) async {
      final (link, chat) = await shown(tester);
      expect(web.controllers, hasLength(1));
      chat.history = 2;
      await tester.tap(find.text('确认台'));
      await _frames(tester);
      final desk = web.controllers.last;
      expect(desk.loads.single, Uri.parse('${_home}desk'));
      desk.finish();
      await _frames(tester);
      expect(desk.scripts, contains(pcDeskFitScript));
      expect(desk.scripts, isNot(contains(pcViewFitScript)));
      await tester.binding.handlePopRoute();
      await _frames(tester);
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack).first).index, 0);
      expect(chat.goBacks, 0);
      await tester.tap(find.text('确认台'));
      await _frames(tester);
      expect(web.controllers, hasLength(2));
      expect(link.starts, 1);
      expect(desk.loads, hasLength(1));
      expect(chat.loads, hasLength(1));
      expect(desk.scripts.last, pcViewWakeScript);
      await link.stop();
      await _frames(tester);
      expect(chat.calls.last, 'loadHtmlString');
      expect(desk.calls.last, 'loadHtmlString');
      expect(find.byType(WebViewWidget, skipOffstage: false), findsNothing);
      expect(find.text('确认台'), findsNothing);
    });

    testWidgets('a failed desk has a separate retry and cannot replace the chat', (tester) async {
      final (_, chat) = await shown(tester);
      await tester.tap(find.text('确认台'));
      await _frames(tester);
      final desk = web.controllers.last;
      desk.fail();
      desk.finish();
      await _frames(tester);
      await tester.tap(find.text('重新打开确认台'));
      await _frames(tester);
      expect(desk.loads, hasLength(2));
      desk.finish();
      await _frames(tester);
      expect(find.text('重新打开确认台'), findsNothing);
      await tester.tap(find.text('对话'));
      await _frames(tester);
      expect(chat.loads, hasLength(1));
      expect(chat.reloads, 0);
    });

    testWidgets('an expired session takes the desk down and ignores stale events', (tester) async {
      await shown(tester);
      await tester.tap(find.text('确认台'));
      await _frames(tester);
      final desk = web.controllers.last;
      desk.route('${_home}pair');
      desk.finish();
      await _frames(tester);
      expect(_pairLine, findsOneWidget);
      expect(find.text('确认台'), findsNothing);
      expect(desk.scripts, isEmpty);
      expect(desk.calls.last, 'loadHtmlString');
    });

    testWidgets('a stalled desk can be retried, even after reading chat while it loads', (tester) async {
      await shown(tester);
      await tester.tap(find.text('确认台'));
      await _frames(tester);
      await tester.tap(find.text('对话'));
      await tester.pump(const Duration(seconds: 21));
      expect(find.text('重新打开确认台'), findsNothing);
      await tester.tap(find.text('确认台'));
      await _frames(tester);
      expect(find.text('重新打开确认台'), findsOneWidget);
      expect(web.controllers, hasLength(2));
      expect(web.controllers.last.loads, hasLength(1));
    });
  });

  group('Android attachments', () {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(() => WebViewPlatform.instance = web = _AndroidPlatform());
    tearDown(() => messenger.setMockMethodCallHandler(_fileChannel, null));

    testWidgets('only the visible tab can ask for Android files', (tester) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(_fileChannel, (call) async {
        calls.add(call);
        return _picked;
      });
      final (_, fake) = await shown(tester);
      final chat = fake as _AndroidController;
      await tester.tap(find.text('确认台'));
      await _frames(tester);
      final desk = web.controllers.last as _AndroidController;
      expect(await desk.onSelect!(_multiple), isEmpty);
      desk.finish();
      await _frames(tester);
      expect(await chat.onSelect!(_multiple), isEmpty);
      expect(await desk.onSelect!(_multiple), _picked);
      expect(calls.single.arguments, containsPair('url', '${_home}desk'));
      await tester.tap(find.text('对话'));
      await _frames(tester);
      expect(await desk.onSelect!(_multiple), isEmpty);
      expect(await chat.onSelect!(_multiple), _picked);
      expect(calls.last.arguments, containsPair('url', _home));
    });

    testWidgets('binds the picker before load and returns only the selected content URIs', (tester) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(_fileChannel, (call) async {
        calls.add(call);
        return _picked;
      });
      await pump(tester);
      await _frames(tester);
      final controller = web.controller as _AndroidController;
      expect(
        controller.calls,
        containsAllInOrder(['fileAccess:false', 'contentAccess:false', 'setOnShowFileSelector', 'loadRequest']),
      );
      expect(await controller.onSelect!(_multiple), isEmpty);
      controller.finish();
      await _frames(tester);
      expect(await controller.onSelect!(_multiple), _picked);
      expect(calls.single.arguments, containsPair('url', _home));
      expect(calls.single.arguments, containsPair('multiple', true));
    });

    for (final retire in [false, true]) {
      testWidgets('drops pending files on ${retire ? 'listener close' : 'new document'}', (tester) async {
        final result = Completer<List<String>>();
        final calls = <String>[];
        messenger.setMockMethodCallHandler(_fileChannel, (call) async {
          calls.add(call.method);
          return call.method == 'pick' ? result.future : null;
        });
        final (link, fake) = await shown(tester);
        final controller = fake as _AndroidController;
        final selection = controller.onSelect!(_multiple);
        await _frames(tester);
        expect(calls, ['pick']);
        if (retire) {
          await link.stop();
        } else {
          controller.start();
        }
        await _frames(tester);
        expect(calls, ['pick', 'cancel']);
        result.complete(_picked);
        expect(await selection, isEmpty);
      });
    }
  });

  group('start order', () {
    testWidgets('a cold start shows the placeholder first, then the relay step, then the page', (tester) async {
      final link = _Link()..gate = Completer<void>();
      await pump(tester, link: link);
      // The very first frame: the placeholder with its step, no WebView and
      // no 「已关闭」 status line.
      expect(_placeholder, findsOneWidget);
      expect(find.text('正在连接中转'), findsOneWidget);
      expect(_webView, findsNothing);
      expect(_statusLine, findsNothing);
      expect(web.controllers, isEmpty);

      link.gate!.complete();
      await _frames(tester);
      // The relay is up: the page loads under the placeholder.
      final controller = web.controller;
      expect(controller.loads, [Uri.parse(_home)]);
      expect(_webView, findsOneWidget);
      expect(_placeholder, findsOneWidget);
      expect(find.text('正在打开电脑 AI世界'), findsOneWidget);
      expect(controller.calls.indexOf('setNavigationDelegate'), lessThan(controller.calls.indexOf('loadRequest')));

      controller.delegate!.onProgress!(60);
      await tester.pump();
      final bar = tester.widget<LinearProgressIndicator>(
        find.descendant(of: _placeholder, matching: find.byType(LinearProgressIndicator)),
      );
      expect(bar.value, closeTo(0.6, 1e-9));

      controller.finish();
      await _frames(tester);
      expect(_placeholder, findsNothing);
      expect(_webView, findsOneWidget);
      expect(_statusLine, findsNothing);
      expect(controller.scripts, contains(pcViewFitScript));
    });

    testWidgets('the placeholder is the only thing the page draws before the load finishes', (tester) async {
      await pump(tester);
      await _frames(tester);
      // The WebView sits under the placeholder: nothing of a blank page shows.
      final stack = find.ancestor(of: _placeholder, matching: find.byType(Stack)).first;
      final children = tester.widget<Stack>(stack).children;
      expect(children.last, isA<PcViewPlaceholder>());
    });
  });

  group('three reasons, each with its own words', () {
    testWidgets('the relay out of reach keeps the page and retries on its own', (tester) async {
      final (link, controller) = await shown(tester);
      link.say(PcViewStatus.retrying);
      await _frames(tester);
      expect(find.descendant(of: _statusLine, matching: find.text(_relayDown)), findsOneWidget);
      // While the link retries with its listener open, the page stays readable.
      expect(_webView, findsOneWidget);
      expect(_placeholder, findsNothing);
      expect(controller.calls, isNot(contains('loadHtmlString')));
      expect(find.textContaining('配对'), findsNothing);

      link.say(PcViewStatus.ready);
      await _frames(tester);
      expect(_statusLine, findsNothing);
      expect(_webView, findsOneWidget);
      expect(web.controllers, hasLength(1));
    });

    testWidgets('the PC side down says so, and the failed load goes again once the PC is back', (tester) async {
      final link = await pump(tester);
      await _frames(tester);
      final controller = web.controller;
      // The page load fails: nothing answers behind the relay.
      controller.fail();
      link.say(PcViewStatus.unreachable);
      await _frames(tester);
      expect(find.descendant(of: _statusLine, matching: find.text(_pcDown)), findsOneWidget);
      expect(find.textContaining('配对'), findsNothing);
      // The WebView's own error page stays covered.
      controller.finish();
      await _frames(tester);
      expect(_placeholder, findsOneWidget);
      expect(controller.reloads, 0);

      link.say(PcViewStatus.ready);
      await _frames(tester);
      expect(controller.reloads, 1);
      expect(_statusLine, findsNothing);
      expect(_placeholder, findsOneWidget);
      controller.finish();
      await _frames(tester);
      expect(_placeholder, findsNothing);
      expect(web.controllers, hasLength(1));
    });

    testWidgets('a page that never arrives says the PC is not answering and loads again on its own', (tester) async {
      // The link is up, but nothing comes back through it (a PC that lost
      // power can leave its old relay port accepting for a while).
      await pump(tester);
      await _frames(tester);
      final controller = web.controller;
      expect(_slowLine, findsNothing);
      await tester.pump(const Duration(seconds: 19));
      expect(_slowLine, findsNothing);
      expect(controller.reloads, 0);

      await tester.pump(const Duration(seconds: 1));
      await _frames(tester);
      expect(find.descendant(of: _slowLine, matching: find.text(_pcDown)), findsOneWidget);
      expect(find.descendant(of: _slowLine, matching: find.widgetWithText(TextButton, '重新连接')), findsOneWidget);
      expect(find.textContaining('配对'), findsNothing);
      expect(controller.reloads, 1);
      expect(_placeholder, findsOneWidget);

      await tester.pump(const Duration(seconds: 20));
      expect(controller.reloads, 2);

      // The page arrives: the line goes and no more loads are sent.
      controller.finish();
      await _frames(tester);
      expect(_slowLine, findsNothing);
      expect(_placeholder, findsNothing);
      await tester.pump(const Duration(seconds: 60));
      expect(controller.reloads, 2);
      expect(web.controllers, hasLength(1));
    });

    testWidgets('only a redirect to the pairing page asks for a new pairing, with the scan key', (tester) async {
      final (_, controller) = await shown(tester);
      expect(_pairLine, findsNothing);
      // AIWorld moves to its pairing page on its own: the session is gone.
      controller.route('http://127.0.0.1:40123/pair');
      await tester.pump();
      expect(find.descendant(of: _pairLine, matching: find.text(_pairAgain)), findsOneWidget);
      expect(find.descendant(of: _pairLine, matching: find.widgetWithText(TextButton, '扫码配对')), findsOneWidget);
      // Back on AIWorld's own pages: nothing to say.
      controller.route(_home);
      await tester.pump();
      expect(_pairLine, findsNothing);
      // A pairing page reached by a document load counts too.
      controller.delegate!.onPageStarted!('http://127.0.0.1:40123/pair?next=%2F');
      await tester.pump();
      expect(_pairLine, findsOneWidget);
    });

    testWidgets('a page elsewhere is not taken for the pairing page', (tester) async {
      final (_, controller) = await shown(tester);
      controller.route('https://example.com/pair');
      await tester.pump();
      expect(_pairLine, findsNothing);
    });

    test('the three texts in both languages, and only the pairing one mentions pairing', () {
      final zh = L10nZh();
      final en = L10nEn();
      expect(zh.pcViewRetrying, _relayDown);
      expect(zh.pcViewUnreachable, _pcDown);
      expect(zh.pcViewNeedsPairing, _pairAgain);
      expect(
        en.pcViewRetrying,
        "Can't reach the Hong Kong SSH host: the phone may be offline or the host briefly away; retrying on its own",
      );
      expect(en.pcViewUnreachable, "The PC is off or AIWorld isn't running there; it reconnects once the PC is back");
      expect(en.pcViewNeedsPairing, 'Pair again: double-click Phone pairing on the PC desktop, then tap Scan');
      for (final text in [zh.pcViewRetrying, zh.pcViewUnreachable]) {
        expect(text, isNot(contains('配对')));
      }
      for (final text in [en.pcViewRetrying, en.pcViewUnreachable]) {
        expect(text.toLowerCase(), isNot(contains('pair')));
      }
      // No relay schedule in the words: when it is off is not the app's to say.
      for (final text in [zh.pcViewRetrying, zh.pcViewUnreachable, en.pcViewRetrying, en.pcViewUnreachable]) {
        expect(text, isNot(matches(RegExp(r'\d{1,2}:\d{2}'))));
      }
    });
  });

  group('closed link', () {
    testWidgets('a closed link destroys the page and leaves only the status line', (tester) async {
      final (link, controller) = await shown(tester);
      final id = controller.webViewIdentifier;
      await link.stop(PcViewStatus.idle);
      await _frames(tester);
      expect(_webView, findsNothing);
      expect(_placeholder, findsNothing);
      expect(find.descendant(of: _statusLine, matching: find.text('10 分钟没用，已断开')), findsOneWidget);
      expect(find.descendant(of: _statusLine, matching: find.widgetWithText(TextButton, '重新连接')), findsOneWidget);
      // Blanked at once, so its scripts stop, then destroyed.
      expect(controller.calls, contains('loadHtmlString'));
      expect(islands.destroyed, contains(id));
    });

    testWidgets('重新连接 opens a fresh page on a fresh listener', (tester) async {
      final (link, _) = await shown(tester);
      await link.stop(PcViewStatus.idle);
      await _frames(tester);
      await tester.tap(find.descendant(of: _statusLine, matching: find.widgetWithText(TextButton, '重新连接')));
      await _frames(tester);
      expect(web.controllers, hasLength(2));
      expect(web.controllers.last.loads, [Uri.parse(_home)]);
      expect(_placeholder, findsOneWidget);
      expect(_statusLine, findsNothing);
    });
  });

  group('return after switching away', () {
    testWidgets('a short trip keeps the page and tells it to catch up', (tester) async {
      final (link, controller) = await shown(tester);
      _leaveApp(tester);
      await tester.pump(const Duration(minutes: 5));
      _comeBack(tester);
      await _frames(tester);
      expect(link.resumes, 1);
      expect(controller.scripts, contains(pcViewWakeScript));
      // The same page: not loaded again, no new WebView.
      expect(controller.loads, hasLength(1));
      expect(web.controllers, hasLength(1));
      expect(_webView, findsOneWidget);
      expect(_placeholder, findsNothing);
    });

    testWidgets('15 minutes away closes the page and the link; coming back loads it fresh', (tester) async {
      final (link, controller) = await shown(tester);
      _leaveApp(tester);
      await tester.pump(const Duration(minutes: 16));
      expect(link.listening, isFalse);
      expect(controller.calls, contains('loadHtmlString'));
      _comeBack(tester);
      await _frames(tester);
      expect(link.resumes, 0);
      expect(controller.scripts, isNot(contains(pcViewWakeScript)));
      expect(web.controllers, hasLength(2));
      expect(web.controllers.last.loads, [Uri.parse(_home)]);
      expect(_placeholder, findsOneWidget);
    });

    testWidgets('the wake script is not sent to a page that has not loaded', (tester) async {
      final link = await pump(tester);
      await _frames(tester);
      _leaveApp(tester);
      await tester.pump(const Duration(seconds: 30));
      _comeBack(tester);
      await _frames(tester);
      expect(link.resumes, 1);
      expect(web.controller.scripts, isNot(contains(pcViewWakeScript)));
    });
  });

  group('as the home', () {
    testWidgets('the app bar leads to the settings and has no switch back to the phone interface', (tester) async {
      await shown(tester);
      expect(find.byKey(const ValueKey('pc-settings')), findsOneWidget);
      expect(find.byTooltip('App 设置'), findsOneWidget);
      expect(find.byTooltip('切到手机界面'), findsNothing);
      expect(find.text('对话'), findsOneWidget);
      expect(find.text('确认台'), findsOneWidget);
    });

    testWidgets('opened from another page it keeps its own title and no settings key', (tester) async {
      await pump(tester, home: false);
      await _frames(tester);
      expect(find.byKey(const ValueKey('pc-settings')), findsNothing);
      expect(find.text('电脑对话'), findsOneWidget);
    });
  });
}
