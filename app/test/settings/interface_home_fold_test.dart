// 设置 › 界面 where 电脑 AI世界 opens on every launch (Android): it is the one
// home on top, and the phone's own interfaces (native, web) sit in a fold below
// it, closed unless one of them is in use. Elsewhere the list stays flat.

import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/state/ui_mode_state.dart';
import 'package:dsh_app/ui/settings/interface_page.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine_settings/support.dart' as engine;

/// A home switched in this session (on Android it lasts until the app closes).
class _Mode extends UiModeController {
  _Mode(this.mode);

  final UiMode mode;

  @override
  UiModeState build() => UiModeState(mode: mode, loaded: true);
}

final _fold = find.byKey(const ValueKey('ui-mode-phone-fold'));
final _pc = find.byKey(const ValueKey('ui-mode-pc'));
final _native = find.byKey(const ValueKey('ui-mode-native'));
final _web = find.byKey(const ValueKey('ui-mode-web'));

List<Override> _overrides({required String os, UiMode? mode}) => [
  ...engine.engineOverrides(DshClient.withCarrier(engine.FakeSettingsHost())),
  operatingSystemProvider.overrideWithValue(os),
  if (mode != null) uiModeProvider.overrideWith(() => _Mode(mode)),
];

Future<void> _pump(
  WidgetTester tester, {
  required String os,
  UiMode? mode,
  Brightness brightness = Brightness.light,
  bool fonts = false,
}) => engine.pumpPage(
  tester,
  const InterfacePage(),
  overrides: _overrides(os: os, mode: mode),
  brightness: brightness,
  height: 1500,
  fonts: fonts,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Android: 电脑 AI世界 on top, the phone interfaces folded away', (tester) async {
    await _pump(tester, os: 'android');
    expect(_pc, findsOneWidget);
    expect(_fold, findsOneWidget);
    expect(find.descendant(of: _fold, matching: find.text('手机本机界面（备用）')), findsOneWidget);
    expect(_native, findsNothing);
    expect(_web, findsNothing);
    // 电脑 AI世界 comes first.
    expect(tester.getTopLeft(_pc).dy, lessThan(tester.getTopLeft(_fold).dy));

    await tester.tap(find.text('手机本机界面（备用）'));
    await engine.settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_native, findsOneWidget);
    expect(_web, findsOneWidget);
  });

  testWidgets('Android with a phone interface in use: the fold is open', (tester) async {
    await _pump(tester, os: 'android', mode: UiMode.native);
    expect(_native, findsOneWidget);
    expect(_web, findsOneWidget);
    expect(_pc, findsOneWidget);
  });

  testWidgets('elsewhere: the flat list, no fold', (tester) async {
    await _pump(tester, os: 'linux');
    expect(_fold, findsNothing);
    expect(_native, findsOneWidget);
    expect(_web, findsOneWidget);
  });

  for (final open in [false, true]) {
    for (final brightness in Brightness.values) {
      final mode = brightness == Brightness.dark ? 'dark' : 'light';
      final name = open ? 'interface_android_fold_open' : 'interface_android';
      testWidgets('$name ($mode)', (tester) async {
        await _pump(tester, os: 'android', brightness: brightness, fonts: true);
        if (open) {
          await tester.tap(find.text('手机本机界面（备用）'));
          await engine.settle(tester);
          await tester.pump(const Duration(seconds: 1));
        }
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_$mode.png'));
      });
    }
  }
}
