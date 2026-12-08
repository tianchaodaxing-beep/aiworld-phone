// What 电脑 AI世界 looks like as the home: its frame while it starts and while
// the page loads, the three reasons it is not connected, a closed link, and
// the setup guide a phone without relay settings opens to. The WebView is a
// blank stand-in (no web engine in tests): the frame around it is what counts.

// The platform interface is what webview_flutter itself builds on.
// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:dsh_app/phone/pc_view/pc_view_link.dart';
import 'package:dsh_app/ui/phone/pc_setup_guide.dart';
import 'package:dsh_app/ui/phone/pc_view_page.dart';
import 'package:dsh_app/ui/plugins/islands/island_platform.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../shell/golden_harness.dart';
import '../../web/support/fake_webview.dart';
import 'pc_view_support.dart';

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  late FakeWebViewPlatform web;
  late IslandPlatform previousIslands;
  WebViewPlatform? previousWeb;
  late FakePcViewLink link;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    previousWeb = WebViewPlatform.instance;
    WebViewPlatform.instance = web = FakeWebViewPlatform();
    previousIslands = IslandPlatform.instance;
    IslandPlatform.instance = FakeIslandPlatform();
  });

  tearDown(() {
    IslandPlatform.instance = previousIslands;
    final previous = previousWeb;
    if (previous != null) WebViewPlatform.instance = previous;
  });

  Widget page({bool held = false}) {
    link = FakePcViewLink();
    if (held) link.gate = Completer<void>();
    return PcViewPage(home: true, link: link);
  }

  /// The first page load finished: AIWorld is on screen.
  Future<void> shown(WidgetTester tester) async {
    await _frames(tester);
    web.controller.finish();
    await _frames(tester);
  }

  // The cold start's first frame: the relay is being reached.
  goldenBoth('pc_home_starting', () => page(held: true));

  // The relay is up and AIWorld is loading.
  goldenBoth(
    'pc_home_loading',
    page,
    before: (tester) async {
      await _frames(tester);
      web.controller.delegate!.onProgress!(40);
      await tester.pump();
    },
  );

  // AIWorld on screen (a blank stand-in): the frame alone.
  goldenBoth('pc_home_frame', page, before: shown);

  // The relay out of reach: the page stays, the line says it retries.
  goldenBoth(
    'pc_home_relay_down',
    page,
    before: (tester) async {
      await shown(tester);
      link.say(PcViewStatus.retrying);
      await _frames(tester);
    },
  );

  // Nothing behind the relay: the PC is off or AIWorld is not running.
  goldenBoth(
    'pc_home_pc_down',
    page,
    before: (tester) async {
      await _frames(tester);
      web.controller.fail();
      link.say(PcViewStatus.unreachable);
      await _frames(tester);
    },
  );

  // AIWorld sent the page to its pairing page.
  goldenBoth(
    'pc_home_needs_pairing',
    page,
    before: (tester) async {
      await shown(tester);
      web.controller.route('http://127.0.0.1:${FakePcViewLink.listenerPort}/pair');
      await _frames(tester);
    },
  );

  // The link closed: no page, only the line and 重新连接.
  goldenBoth(
    'pc_home_closed',
    page,
    before: (tester) async {
      await shown(tester);
      await link.stop(PcViewStatus.idle);
      await _frames(tester);
    },
  );

  // No relay settings yet.
  goldenBoth('pc_setup_guide', () => const PcSetupGuide());
}
