// 电脑 AI世界 as the home keeps what the native home runs besides its pages:
// without the update check and the phone link host, a fix could no longer
// reach a phone whose home it is. On Android every launch opens it, whatever
// was stored; without relay settings the setup guide shows in its place, with
// the same pieces running, until the relay is set up. What the share sheet
// sends lands where it can.

import 'dart:convert';

import 'package:dsh_app/links/app_links.dart';
import 'package:dsh_app/phone/link/phone_link.dart';
import 'package:dsh_app/runtime/android_background_turns.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/state/attachments.dart';
import 'package:dsh_app/state/compose_inbox.dart';
import 'package:dsh_app/state/hosts_state.dart';
import 'package:dsh_app/state/settings_state.dart';
import 'package:dsh_app/state/ui_mode_state.dart';
import 'package:dsh_app/ui/notify/chat_alert_host.dart';
import 'package:dsh_app/ui/phone/pc_home.dart';
import 'package:dsh_app/ui/phone/phone_link_settings.dart';
import 'package:dsh_app/ui/shell/system_entry_host.dart';
import 'package:dsh_app/ui/update/update_launch_check.dart';
import 'package:dsh_app/ui/web/mode_home.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shell/golden_harness.dart';
import '../support.dart' show FixedActiveHost, FixedHosts;

/// The phone link with a way to say its settings changed, as saving them does.
/// It counts its starts instead of reading the phone's key store, which has
/// no platform side in a widget test.
class _Link extends PhoneLink {
  int starts = 0;

  @override
  Future<void> start() async => starts++;

  void announce(PhoneLinkConfig next) {
    config = next;
    loaded = true;
    notifyListeners();
  }
}

/// A share sheet that queued [queued] before anything was built.
class _Queued extends ComposeInbox {
  _Queued(this.queued);

  final List<ComposeRequest> queued;

  @override
  List<ComposeRequest> build() => List.unmodifiable(queued);
}

const _pageText = '电脑 AI世界页面';
const _guideText = '中转设置引导';
const _native = '原生首页';
const _web = '网页首页';

final _relay = <String, Object?>{
  // Off: the test reads the settings without opening a relay login.
  'enabled': false,
  'host': 'relay.example',
  'sshPort': 22,
  'user': 'phone',
  'remotePort': 22410,
  'fingerprint': 'SHA256:${'A' * 43}',
};

List<Override> _android(PhoneLink link) => [
  operatingSystemProvider.overrideWithValue('android'),
  activeHostProvider.overrideWith(() => FixedActiveHost(HostRef.local)),
  hostsProvider.overrideWith(FixedHosts.new),
  localRuntimeProvider.overrideWith(() => FakeRuntime(LocalRuntimeState(loaded: true, status: runningStatus))),
  settingsProvider.overrideWith(() => FakeSettings(const AppSettings(loaded: true))),
  phoneLinkProvider.overrideWithValue(link),
  // The local engine's background turns have nothing to do with this home.
  androidBackgroundTurnsProvider.overrideWith((ref) {}),
];

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Away from the home before its first timers matter.
Future<void> _leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  test('on Android: the update check, the phone link, links and the share sheet', () {
    expect(PcHome.hostsFor('android').map((w) => w.runtimeType), [
      UpdateLaunchCheck,
      PhoneLinkHost,
      LinkHost,
      SystemEntryHost,
    ]);
  });

  test('elsewhere: no phone link, the rest as on Android', () {
    expect(PcHome.hostsFor('ios').map((w) => w.runtimeType), [UpdateLaunchCheck, LinkHost, SystemEntryHost]);
  });

  Future<(_Link, ProviderContainer)> pump(
    WidgetTester tester,
    Map<String, Object> prefs, {
    List<ComposeRequest> inbox = const [],
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    usePhoneSurface(tester);
    final link = _Link();
    await tester.pumpWidget(
      goldenApp(
        home: ModeHome(
          native: const Text(_native),
          web: (_) => const Text(_web),
          pc: const PcHome(
            page: Scaffold(body: Text(_pageText)),
            guide: Scaffold(body: Text(_guideText)),
          ),
        ),
        brightness: Brightness.light,
        overrides: [..._android(link), if (inbox.isNotEmpty) composeInboxProvider.overrideWith(() => _Queued(inbox))],
      ),
    );
    // The very first frame is already the PC home: no frame of another one.
    expect(find.byType(PcHome), findsOneWidget);
    expect(find.text(_native), findsNothing);
    expect(find.text(_web), findsNothing);
    final container = ProviderScope.containerOf(tester.element(find.byType(PcHome)));
    return (link, container);
  }

  void expectHosts() {
    for (final type in [UpdateLaunchCheck, PhoneLinkHost, LinkHost, SystemEntryHost, ChatAlertHost]) {
      expect(find.byType(type), findsOneWidget, reason: '$type');
    }
  }

  group('four phones', () {
    final settings = jsonEncode(_relay);

    testWidgets('relay set up, native stored: 电脑 AI世界', (tester) async {
      await pump(tester, {UiModeController.relaySettingsKey: settings, UiModeController.key: 'native'});
      await _frames(tester);
      expect(find.text(_pageText), findsOneWidget);
      expect(find.text(_native), findsNothing);
      await _leave(tester);
    });

    testWidgets('relay set up, web stored: 电脑 AI世界', (tester) async {
      await pump(tester, {UiModeController.relaySettingsKey: settings, UiModeController.key: 'web'});
      await _frames(tester);
      expect(find.text(_pageText), findsOneWidget);
      expect(find.text(_web), findsNothing);
      await _leave(tester);
    });

    testWidgets('a new install with the relay set up: 电脑 AI世界', (tester) async {
      await pump(tester, {UiModeController.relaySettingsKey: settings});
      await _frames(tester);
      expect(find.text(_pageText), findsOneWidget);
      await _leave(tester);
    });

    testWidgets('no relay settings: the setup guide', (tester) async {
      await pump(tester, {UiModeController.key: 'native'});
      await _frames(tester);
      expect(find.text(_guideText), findsOneWidget);
      expect(find.text(_pageText), findsNothing);
      expect(find.text(_native), findsNothing);
      await _leave(tester);
    });

    testWidgets('incomplete relay settings: the setup guide', (tester) async {
      await pump(tester, {
        UiModeController.relaySettingsKey: jsonEncode({'host': 'relay.example', 'user': 'phone'}),
      });
      await _frames(tester);
      expect(find.text(_guideText), findsOneWidget);
      await _leave(tester);
    });
  });

  group('background pieces', () {
    testWidgets('run under 电脑 AI世界, and the phone link starts', (tester) async {
      final (link, _) = await pump(tester, {UiModeController.relaySettingsKey: jsonEncode(_relay)});
      await _frames(tester);
      expect(find.text(_pageText), findsOneWidget);
      expectHosts();
      expect(link.starts, 1);
      await _leave(tester);
    });

    testWidgets('run under the setup guide too', (tester) async {
      final (link, _) = await pump(tester, {});
      await _frames(tester);
      expect(find.text(_guideText), findsOneWidget);
      expectHosts();
      expect(link.starts, 1);
      await _leave(tester);
    });

    testWidgets('run while the saved settings are still being read', (tester) async {
      await pump(tester, {});
      expect(find.text('正在连接中转'), findsOneWidget);
      expectHosts();
      await _leave(tester);
    });
  });

  testWidgets('saving the relay settings opens 电脑 AI世界 in place of the guide', (tester) async {
    final (link, _) = await pump(tester, {});
    await _frames(tester);
    expect(find.text(_guideText), findsOneWidget);
    link.announce(PhoneLinkConfig.fromJson(_relay));
    await _frames(tester);
    expect(find.text(_pageText), findsOneWidget);
    expect(find.text(_guideText), findsNothing);
    await _leave(tester);
  });

  testWidgets('the guide: two steps, the settings key, and a key to the relay settings', (tester) async {
    SharedPreferences.setMockInitialValues({});
    usePhoneSurface(tester);
    await tester.pumpWidget(
      goldenApp(
        home: const PcHome(page: Scaffold(body: Text(_pageText))),
        brightness: Brightness.light,
        overrides: _android(_Link()),
      ),
    );
    await _frames(tester);
    expect(find.text('先连上电脑 AI世界'), findsOneWidget);
    expect(find.text('第一步：填好中转'), findsOneWidget);
    expect(find.text('第二步：扫码配对'), findsOneWidget);
    expect(find.byKey(const ValueKey('pc-settings')), findsOneWidget);
    final relay = find.byKey(const ValueKey('pc-guide-relay'));
    await tester.ensureVisible(relay);
    await tester.pump();
    await tester.tap(relay);
    await _frames(tester);
    expect(find.byType(PhoneLinkSettings), findsOneWidget);
    await _leave(tester);
  });

  group('the share sheet', () {
    late List<MethodCall> platform;

    setUp(() => platform = []);

    void recordPlatform(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        platform.add(call);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
    }

    testWidgets('shared text goes to the clipboard, with a note to paste it into AI世界', (tester) async {
      recordPlatform(tester);
      final (_, container) = await pump(tester, {UiModeController.relaySettingsKey: jsonEncode(_relay)});
      await _frames(tester);
      container.read(composeInboxProvider.notifier).push(const ComposeRequest(text: '把这段发到电脑'));
      await _frames(tester);
      final copied = platform.where((c) => c.method == 'Clipboard.setData').map((c) => (c.arguments as Map)['text']);
      expect(copied, ['把这段发到电脑']);
      expect(find.text('分享的文字已复制：在电脑 AI世界的输入框里长按粘贴'), findsOneWidget);
      expect(container.read(composeInboxProvider), isEmpty);
      await _leave(tester);
    });

    testWidgets('shared files cannot reach the page, which it says', (tester) async {
      recordPlatform(tester);
      final (_, container) = await pump(tester, {UiModeController.relaySettingsKey: jsonEncode(_relay)});
      await _frames(tester);
      container
          .read(composeInboxProvider.notifier)
          .push(ComposeRequest(attachments: [DraftAttachment(name: 'a.txt', bytes: Uint8List.fromList([1, 2, 3]))]));
      await _frames(tester);
      expect(platform.where((c) => c.method == 'Clipboard.setData'), isEmpty);
      expect(find.text('电脑 AI世界收不了从别的 App 分享来的文件'), findsOneWidget);
      expect(container.read(composeInboxProvider), isEmpty);
      await _leave(tester);
    });

    testWidgets('a share queued before the home was built is taken too', (tester) async {
      recordPlatform(tester);
      final (_, container) = await pump(tester, {}, inbox: [const ComposeRequest(text: '先排队的文字')]);
      await _frames(tester);
      final copied = platform.where((c) => c.method == 'Clipboard.setData').map((c) => (c.arguments as Map)['text']);
      expect(copied, ['先排队的文字']);
      expect(container.read(composeInboxProvider), isEmpty);
      await _leave(tester);
    });
  });
}
