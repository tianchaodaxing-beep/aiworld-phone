// Interaction: switching hosts from the sheet (with the first-use host-key
// check), relay trust, saving an SSH host, and going back to 本机.

import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/remote/secret_store.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/connection_state.dart';
import 'package:dsh_app/state/hosts_state.dart';
import 'package:dsh_app/ui/remote/host_switcher.dart';
import 'package:dsh_app/ui/remote/remote_screen.dart';
import 'package:dsh_app/ui/remote/ssh_host_form.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shell/golden_harness.dart';
import 'support/fake_relay.dart';
import 'support/fake_ssh.dart';

const _unpinned = SshHostConfig(id: 'ssh-lab', name: '实验室服务器', host: 'lab.example.com', user: 'root');

void main() {
  late MemorySecretStore secrets;
  late FakeSshServer server;
  late FakeRelayBackend relay;
  HostLinkStatus linkStatus = HostLinkStatus.idle;

  setUp(() {
    linkStatus = HostLinkStatus.idle;
    secrets = MemorySecretStore();
    server = FakeSshServer();
    relay = FakeRelayBackend(
      user: sampleRelayUser,
      hosts: const [
        RelayHost(
          id: 'mac',
          name: '家里的 Mac',
          online: true,
          platform: 'darwin',
          fingerprint: '3F2A 9C41 07BE',
          trust: RelayTrust.unpinned,
        ),
      ],
    );
    SharedPreferences.setMockInitialValues({
      HostsController.prefsKey: jsonEncode([sampleSsh.toJson(), _unpinned.toJson()]),
    });
  });

  List<Override> overrides({bool mockRelay = true}) => [
    secretStoreProvider.overrideWithValue(secrets),
    networkKicksProvider.overrideWithValue(const Stream.empty()),
    if (mockRelay) relayBackendProvider.overrideWithValue(relay),
    sshTransportFactoryProvider.overrideWithValue(server.connect),
    // Keep links idle: these tests are about the UI, not connecting.
    hostLinkStatusProvider.overrideWith((ref, host) => Stream.value(linkStatus)),
    urlOpenerProvider.overrideWithValue((_) async => true),
    localRuntimeProvider.overrideWith(() => FakeRuntime(const LocalRuntimeState(loaded: true, status: runningStatus))),
  ];

  Future<ProviderContainer> pump(WidgetTester tester, Widget home, {bool mockRelay = true}) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(goldenApp(home: home, brightness: Brightness.light, overrides: overrides(mockRelay: mockRelay)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> frames(WidgetTester tester, [int n = 8]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  testWidgets('startup ignores a saved retired relay host without deleting it', (tester) async {
    const saved = HostRef.relay('mac');
    SharedPreferences.setMockInitialValues({ActiveHostController.prefsKey: saved.encode()});
    final container = await pump(tester, const RemoteScreen(), mockRelay: false);
    await frames(tester, 3);
    expect(container.read(activeHostProvider), HostRef.local);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ActiveHostController.prefsKey), saved.encode());
    expect(container.read(relayBackendProvider).available, isFalse);
    expect(find.byKey(const ValueKey('remote-account')), findsNothing);
  });

  testWidgets('signed-out remote hosts page has no provider or self-hosted sign-in', (tester) async {
    relay.user = null;
    await pump(tester, const RemoteScreen());
    await frames(tester, 3);
    for (final provider in ['GitHub', '知乎', 'Google']) {
      expect(find.widgetWithText(FilledButton, '使用 $provider 登录'), findsNothing);
    }
    expect(find.text(appL10n.remoteSelfHostedEmailSignIn), findsNothing);
    expect(relay.loginProviderIds, isEmpty);
    expect(relay.passwordLogins, isEmpty);
    expect(find.text(appL10n.remoteWebConsole), findsNothing);
    expect(find.text(appL10n.remoteSshHosts), findsOneWidget);
  });

  testWidgets('a retired relay list error exposes no refresh or retry', (tester) async {
    relay.listError = StateError('raw fixture server error');
    await pump(tester, const RemoteScreen());
    await frames(tester, 3);
    expect(find.text('没能获取主机列表 · 轻点重试'), findsNothing);
    expect(find.text('还没有主机'), findsNothing);
    expect(find.textContaining('raw fixture server'), findsNothing);
    expect(find.byTooltip(appL10n.remoteRefreshHosts), findsNothing);
  });

  testWidgets('a cached relay account and hosts never appear in the remote list', (tester) async {
    final semantics = tester.ensureSemantics();
    relay.hosts = [sampleRelayHosts.first, const RelayHost(id: 'second', name: '另一台主机', online: true)];
    await pump(tester, const RemoteScreen());
    await frames(tester, 3);
    expect(find.byKey(const ValueKey('remote-account')), findsNothing);
    expect(find.byKey(const ValueKey('remote-row-mac')), findsNothing);
    expect(find.byKey(const ValueKey('remote-row-second')), findsNothing);
    expect(find.byKey(const ValueKey('remote-status-mac')), findsNothing);
    expect(find.byKey(const ValueKey('remote-status-second')), findsNothing);
    expect(find.semantics.byLabel('另一台主机'), findsNothing);
    semantics.dispose();
    expect(find.byTooltip(appL10n.remoteRefreshHosts), findsNothing);
    expect(relay.connected, isEmpty);
  });

  testWidgets('relay hosts remain hidden through an offline-to-online change', (tester) async {
    for (final online in [false, true]) {
      relay.hosts = [RelayHost(id: 'nas', name: '书房 NAS', online: online)];
      await tester.pumpWidget(const SizedBox());
      await pump(tester, const RemoteScreen());
      await frames(tester, 3);
      expect(find.text('书房 NAS'), findsNothing);
      expect(find.byKey(const ValueKey('remote-row-nas')), findsNothing);
      expect(find.text('信任这台主机？'), findsNothing);
      expect(relay.approved, isEmpty);
      expect(relay.connected, isEmpty);
    }
  });

  testWidgets('host switcher exposes the active row as selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, const _Launcher());
    await openSheet(tester);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('host-row-local-local'))).flagsCollection.isSelected,
      Tristate.isTrue,
    );
    semantics.dispose();
  });

  testWidgets('picking a host with a pinned key switches right away', (tester) async {
    final c = await pump(tester, const _Launcher());
    await openSheet(tester);
    await tester.tap(find.text('电脑'));
    await frames(tester);
    expect(c.read(activeHostProvider), HostRef.ssh(sampleSsh.id));
    expect(find.text('切换主机'), findsNothing, reason: 'sheet closed');
  });

  testWidgets('first use of an SSH host asks to trust its key, then pins it', (tester) async {
    final c = await pump(tester, const _Launcher());
    await openSheet(tester);
    await tester.tap(find.text('实验室服务器'));
    await frames(tester);
    expect(find.text('信任这台主机？'), findsOneWidget);
    expect(find.text(server.hostKey.fingerprint), findsOneWidget);
    await tester.tap(find.text('信任并连接'));
    await frames(tester);
    expect(c.read(hostsProvider).sshById('ssh-lab')!.hostKeyFingerprint, server.hostKey.fingerprint);
    expect(c.read(activeHostProvider), const HostRef.ssh('ssh-lab'));
  });

  testWidgets('declining the key keeps the current host', (tester) async {
    final c = await pump(tester, const _Launcher());
    await openSheet(tester);
    await tester.tap(find.text('实验室服务器'));
    await frames(tester);
    await tester.tap(find.text('取消'));
    await frames(tester);
    expect(c.read(activeHostProvider), HostRef.local);
    expect(c.read(hostsProvider).sshById('ssh-lab')!.hostKeyFingerprint, isNull);
  });

  testWidgets('the phase-one host switcher cannot choose a retired relay host', (tester) async {
    final container = await pump(tester, const _Launcher());
    expect((await container.read(relayAccountProvider.future)).signedIn, isTrue);
    await openSheet(tester);
    expect(find.text('电脑'), findsOneWidget);
    expect(find.text('家里的 Mac'), findsNothing);
    expect(find.text('3F2A 9C41 07BE'), findsNothing);
    expect(find.text('信任这台主机？'), findsNothing);
    expect(container.read(activeHostProvider), HostRef.local);
    expect(relay.approved, isEmpty);
    expect(relay.connected, isEmpty);
  });

  for (final server in ['https://remote.example.com', 'http://public.example.com']) {
    testWidgets('a legacy self-hosted server cannot open a sign-in form ($server)', (tester) async {
      relay.user = null;
      SharedPreferences.setMockInitialValues({RelayServerController.prefsKey: server});
      await pump(tester, const RemoteScreen(), mockRelay: false);
      await frames(tester, 3);
      expect(find.text(appL10n.remoteSelfHostedEmailSignIn), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(relay.passwordLogins, isEmpty);
      expect(relay.connected, isEmpty);
    });
  }

  group('where the password is kept', () {
    final zh = lookupL10n(AppLocale.zhCN);
    Future<void> form(WidgetTester tester, String os) async {
      usePhoneSurface(tester);
      tester.view.physicalSize = const Size(390 * 2, 2400 * 2);
      await tester.pumpWidget(
        goldenApp(
          home: const SshHostFormPage(),
          brightness: Brightness.light,
          overrides: [...overrides(), operatingSystemProvider.overrideWithValue(os)],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('on HarmonyOS names no Android', (tester) async {
      await form(tester, 'ohos');
      expect(find.text(zh.harmonyPasswordStorageHelp), findsOneWidget);
      expect(find.textContaining('Android'), findsNothing);
    });

    testWidgets('on Android as ever', (tester) async {
      await form(tester, 'android');
      expect(find.text(zh.remotePasswordStorageHelp), findsOneWidget);
    });
  });

  testWidgets('saving a new SSH host keeps the password out of preferences', (tester) async {
    final c = await pump(tester, const SshHostFormPage());
    await tester.enterText(find.byType(TextField).at(0), '书房电脑');
    await tester.enterText(find.byType(TextField).at(1), '10.0.0.8');
    await tester.enterText(find.byType(TextField).at(2), 'me');
    await tester.enterText(find.byType(TextField).at(4), 's3cret');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await frames(tester);
    await tester.tap(find.text('保存'));
    await frames(tester);
    final saved = c.read(hostsProvider).ssh.firstWhere((h) => h.name == '书房电脑');
    expect(saved.host, '10.0.0.8');
    expect(saved.user, 'me');
    expect(saved.launchCommand, 'dsh web');
    expect(secrets.values[SshSecrets.passwordKey(saved.id)], 's3cret');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(HostsController.prefsKey), isNot(contains('s3cret')));
  });

  testWidgets('moving a host to another address drops its pinned key', (tester) async {
    secrets.values[SshSecrets.passwordKey(sampleSsh.id)] = 'pw';
    final c = await pump(tester, const SshHostFormPage(existing: sampleSsh));
    await frames(tester, 3);
    await tester.enterText(find.byType(TextField).at(1), '10.0.0.99');
    await tester.pump();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await frames(tester);
    expect(find.text(sampleSsh.hostKeyFingerprint!), findsNothing);
    expect(find.textContaining('还没有确认'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await frames(tester);
    final saved = c.read(hostsProvider).sshById(sampleSsh.id)!;
    expect(saved.host, '10.0.0.99');
    expect(saved.hostKeyFingerprint, isNull);
    expect(secrets.values[SshSecrets.passwordKey(sampleSsh.id)], 'pw', reason: 'stored secret loaded and kept');
  });

  testWidgets('the form keys sit on a solid bar: nothing scrolls through', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      goldenApp(home: const SshHostFormPage(), brightness: Brightness.dark, overrides: overrides()),
    );
    await frames(tester);
    for (final label in ['测试连接', '保存']) {
      final key = tester.getRect(
        find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)),
      );
      final solid = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((w) => w is ColoredBox && w.color.a == 1),
      );
      expect(
        solid
            .evaluate()
            .map((e) => tester.getRect(find.byWidget(e.widget)))
            .where((r) => r.contains(key.topLeft) && r.contains(key.bottomRight)),
        isNotEmpty,
        reason: label,
      );
    }
  });

  testWidgets('the form explains what is missing', (tester) async {
    await pump(tester, const SshHostFormPage());
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await frames(tester);
    await tester.tap(find.text('保存'));
    await frames(tester);
    expect(find.text('填写主机地址（IP 或域名）'), findsOneWidget, reason: 'shown under the field it is about');
  });

  testWidgets('切回本机 from the remote page', (tester) async {
    SharedPreferences.setMockInitialValues({
      HostsController.prefsKey: jsonEncode([sampleSsh.toJson()]),
      ActiveHostController.prefsKey: HostRef.ssh(sampleSsh.id).encode(),
    });
    final c = await pump(tester, const RemoteScreen());
    await frames(tester, 3);
    expect(c.read(activeHostProvider), HostRef.ssh(sampleSsh.id));
    await tester.tap(find.text('切回本机'));
    await tester.pump();
    expect(c.read(activeHostProvider), HostRef.local);
  });
}

class _Launcher extends StatelessWidget {
  const _Launcher();

  @override
  Widget build(BuildContext context) {
    return AppBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showHostSheet(context, onManage: () {}),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
  }
}
