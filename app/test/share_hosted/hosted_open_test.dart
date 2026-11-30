// Hosted links opened in the app (link router, shared text, `dshgo://`), the
// landing page on the share host (old github.io links still read), and the
// two entries to 「我的分享链接」.

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/links/app_links.dart';
import 'package:dsh_app/links/share_intake.dart';
import 'package:dsh_app/share_code/share_link.dart';
import 'package:dsh_app/share_hosted/hosted_client.dart';
import 'package:dsh_app/share_hosted/hosted_config.dart';
import 'package:dsh_app/share_hosted/hosted_crypto.dart';
import 'package:dsh_app/share_hosted/hosted_link.dart';
import 'package:dsh_app/share_hosted/hosted_links_state.dart';
import 'package:dsh_app/state/settings_state.dart';
import 'package:dsh_app/ui/replay/conversation_out.dart' show ManageLinksButton, conversationLinkMakerProvider;
import 'package:dsh_app/ui/replay/replay_page.dart';
import 'package:dsh_app/ui/share_hosted/hosted_links_page.dart';
import 'package:dsh_app/ui/share_hosted/hosted_links_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../chat/support/harness.dart';
import 'hosted_client_test.dart' show FakeHost;
import 'hosted_links_state_test.dart' show MemoryStore, link;

void main() {
  group('landing page', () {
    test('phase one ships no public landing host and still reads old offline share codes', () {
      expect(shareHostOrigin, isEmpty);
      expect(Uri.parse(shareLandingUrl).hasAuthority, isFalse);
      const code = 'abc123.ABCDEFGH';
      for (final base in legacyShareLandingUrls) {
        final uri = Uri.parse('$base#p=$code');
        expect(isLandingUri(uri), isTrue, reason: base);
        expect(ShareLink.parse(uri)?.code, code, reason: base);
        expect(ShareLink.find('看看这个 $base#p=$code 很好用')?.code, code, reason: base);
      }
      expect(ShareLink.parse(Uri.parse('https://go.dshtui.com/share/#p=$code')), isNull);
      expect(ShareLink.parse(Uri.parse('dshgo://share/plugin?p=$code'))?.code, code);
      expect(isLandingUri(Uri.parse('https://ccch1mneyyy.github.io/dsh-go/other/')), isFalse);
    });
  });

  test('phase one does not create a hosted link maker', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(conversationLinkMakerProvider), isNull);
  });

  group('recognizing past hosted links', () {
    final key = encodeHostedKey(newHostedKey());
    for (final scheme in ['https', 'dshgo']) {
      test('$scheme historical hosted link is parsed as data but never selected by intake', () {
        final url = '$scheme://go.dshtui.com/c/Ab3dE5gH9k#k=$key';
        expect(parseHostedUrl(url)?.origin, 'https://go.dshtui.com');
        expect(isHostedLink(Uri.parse(url)), isFalse);
        expect(findHostedUrl('看这个：$url。'), isNull);
        expect(IncomingShare(text: url).hostedLink, isNull);
        expect(
          IncomingShare(text: url, files: const [SharedFile(path: '/p', name: 'a.png')]).hostedLink,
          isNull,
        );
      });
    }

    test('foreign or malformed hosted URLs are never selected', () {
      for (final url in [
        'https://evil.example/c/Ab3dE5gH9k#k=$key',
        'https://go.dshtui.com:8443/c/Ab3dE5gH9k#k=$key',
        'https://go.dshtui.com/c/Ab3dE5gH9k#k=short',
        '随便聊聊',
      ]) {
        expect(isHostedLink(Uri.parse(url)), isFalse);
        expect(findHostedUrl(url), isNull);
      }
    });
  });

  group('opening through the link router', () {
    late FakeHost host;
    late String key;
    late LinkRouter router;

    Future<AppLinks> pumpHome(WidgetTester tester) async {
      usePhoneView(tester);
      host = FakeHost();
      final raw = newHostedKey();
      key = encodeHostedKey(raw);
      final links = AppLinks();
      router = LinkRouter(links.links, grace: Duration.zero);
      addTearDown(links.dispose);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testApp(
          const Scaffold(body: LinkHost()),
          overrides: [
            settingsProvider.overrideWith(() => TestSettings()),
            linkRouterProvider.overrideWithValue(router),
            hostedShareClientProvider.overrideWithValue(HostedShareClient(client: host.client)),
            hostedLinkStoreProvider.overrideWithValue(MemoryStore()),
          ],
        ),
      );
      await pumpFrames(tester, 2);
      return links;
    }

    for (final scheme in ['https', 'dshgo']) {
      testWidgets('$scheme valid share is declined by the phase-one router', (tester) async {
        final links = await pumpHome(tester);
        final uri = Uri.parse('$scheme://go.dshtui.com/c/M000000001#k=$key');
        expect(parseHostedUrl(uri.toString())?.id, 'M000000001');
        links.add(uri);
        await pumpFrames(tester, 8);
        expect(find.text(appL10n.stateLinkOpenFailed), findsOneWidget);
        expect(find.byType(ReplayPage), findsNothing);
        expect(host.requests, isEmpty);
      });
    }
  });

  group('entries to 「我的分享链接」', () {
    final saved = [link('M000000001'), link('M000000002')];

    testWidgets('settings hides share management even when historical links are saved', (tester) async {
      usePhoneView(tester);
      await tester.pumpWidget(
        testApp(
          const Scaffold(body: Column(children: [HostedLinksSettingsTile()])),
          overrides: [hostedLinkStoreProvider.overrideWithValue(MemoryStore(saved))],
        ),
      );
      await pumpFrames(tester, 2);
      expect(find.text('我的分享链接'), findsNothing);
      expect(find.text('2'), findsNothing);
      expect(find.byType(HostedLinksPage), findsNothing);
      expect(find.text(saved.first.title), findsNothing);
    });

    testWidgets('no count when there are none', (tester) async {
      usePhoneView(tester);
      await tester.pumpWidget(
        testApp(
          const Scaffold(body: Column(children: [HostedLinksSettingsTile()])),
          overrides: [hostedLinkStoreProvider.overrideWithValue(MemoryStore())],
        ),
      );
      await pumpFrames(tester, 2);
      expect(find.text('0'), findsNothing);
    });

    testWidgets('「我的分享链接」 closes the sheet and opens the page', (tester) async {
      usePhoneView(tester);
      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => const SizedBox(height: 200, child: Center(child: ManageLinksButton())),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          overrides: [hostedLinkStoreProvider.overrideWithValue(MemoryStore(saved))],
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('我的分享链接'));
      await tester.pumpAndSettle();
      expect(find.byType(HostedLinksPage), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      Navigator.of(tester.element(find.byType(HostedLinksPage))).pop();
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });
  });

  test('a stored link never becomes a recognized hosted URL', () {
    final saved = link('A000000003');
    final url = saved.url.replaceFirst('https://go.example', 'https://go.dshtui.com');
    expect(parseHostedUrl(url)?.id, saved.id);
    expect(isHostedLink(Uri.parse(url)), isFalse);
  });
}
