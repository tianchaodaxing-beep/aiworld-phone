import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/links/app_links.dart';
import 'package:dsh_app/links/plugin_links.dart';
import 'package:dsh_app/state/plugins_state.dart';
import 'package:dsh_app/ui/plugins/plugin_detail_sheet.dart';
import 'package:dsh_app/ui/plugins/plugins_screen.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../chat/support/harness.dart';
import '../plugins/support/fake_plugin_host.dart';

void main() {
  test('old official plugin URLs and originless paths have no phase-one handler', () {
    expect(marketPluginLink('@dsh-go/media'), '/p/%40dsh-go%2Fmedia');
    for (final link in [
      'https://go.dshtui.com/p/%40dsh-go%2Fmedia',
      'dshgo://go.dshtui.com/p/@dsh-go/media',
      'https://GO.DSHTUI.COM/p/dsh-approval-gate/',
      'https://example.invalid/p/novel-writer',
      'https://go.dshtui.com/c/a1B2c3D4e5',
      'https://me@go.dshtui.com/p/dsh-media',
      'https://go.dshtui.com:8443/p/dsh-media',
      marketPluginLink('@dsh-go/media'),
    ]) {
      expect(marketPluginLinkName(Uri.parse(link)), isNull, reason: link);
    }
  });

  testWidgets('the direct market tab opens installed plugins without fetching any catalog', (tester) async {
    final carrier = FakePluginCarrier();
    final client = DshClient.withCarrier(carrier);
    addTearDown(client.close);
    carrier.handlers['pluginManager/listBundles'] = (_) => sampleBundles;
    var fetches = 0;
    usePhoneView(tester);
    await tester.pumpWidget(testApp(
      const PluginsScreen(initialTab: PluginsTab.market),
      overrides: pluginOverrides(fakeHost(client), official: () async {
        fetches++;
        return officialFixtureMarket();
      }),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(PluginsScreen), findsOneWidget);
    expect(find.text(appL10n.pluginsMarketTitle), findsNothing);
    expect(find.byTooltip(appL10n.pluginsMarketTitle), findsNothing);
    expect(find.byType(MarketPluginSheet), findsNothing);
    expect(fetches, 0);
    expect(carrier.argsOf('pluginManager/installBundle'), isEmpty);
  });

  testWidgets('external plugin-market links cannot reach a catalog or detail sheet', (tester) async {
    final links = AppLinks();
    final router = LinkRouter(links.links, grace: Duration.zero);
    addTearDown(links.dispose);
    addTearDown(router.dispose);
    var fetches = 0;
    usePhoneView(tester);
    await tester.pumpWidget(testApp(
      const Scaffold(body: LinkHost()),
      overrides: [
        linkRouterProvider.overrideWithValue(router),
        officialMarketFetcherProvider.overrideWithValue(() async {
          fetches++;
          return officialFixtureMarket();
        }),
      ],
    ));
    await tester.pump();

    for (final link in [
      'dshgo://go.dshtui.com/p/%40dsh-go%2Fmedia',
      'https://go.dshtui.com/p/novel-writer',
      'dshgo://go.dshtui.com/p/nope',
    ]) {
      expect(await router.open(Uri.parse(link)), isFalse);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MarketPluginSheet), findsNothing);
      expect(find.text(appL10n.stateLinkOpenFailed), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    }
    expect(fetches, 0);
  });
}
