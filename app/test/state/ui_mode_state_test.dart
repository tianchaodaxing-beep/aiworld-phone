import 'dart:convert';

import 'package:dsh_app/state/ui_mode_state.dart';
import 'package:dsh_app/ui/web/web_target.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<UiModeState> _loaded(ProviderContainer c) async {
  c.read(uiModeProvider);
  for (var i = 0; i < 20 && !c.read(uiModeProvider).loaded; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  return c.read(uiModeProvider);
}

void main() {
  test('a new install starts native', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(uiModeProvider).loaded, isFalse);
    final state = await _loaded(c);
    expect(state.mode, UiMode.native);
    expect(state.web, isFalse);
  });

  test('the choice is kept and the next launch opens straight into it', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ProviderContainer();
    await _loaded(first);
    await first.read(uiModeProvider.notifier).set(UiMode.web);
    expect(first.read(uiModeProvider).mode, UiMode.web);
    first.dispose();
    expect((await SharedPreferences.getInstance()).getString(UiModeController.key), 'web');

    final next = ProviderContainer();
    addTearDown(next.dispose);
    expect((await _loaded(next)).mode, UiMode.web);
  });

  test('an unknown stored value falls back to native', () async {
    SharedPreferences.setMockInitialValues({UiModeController.key: 'holo'});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect((await _loaded(c)).mode, UiMode.native);
  });

  test('a switch made while the store is read stands', () async {
    SharedPreferences.setMockInitialValues({UiModeController.key: 'native'});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(uiModeProvider);
    await c.read(uiModeProvider.notifier).set(UiMode.web);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(uiModeProvider).mode, UiMode.web);
  });

  final relay = jsonEncode({
    'enabled': true,
    'host': 'relay.example',
    'sshPort': 22,
    'user': 'phone',
    'remotePort': 22410,
    'fingerprint': 'SHA256:${'A' * 43}',
  });

  test('a phone with complete relay settings opens 电脑 AI世界 once, and a later choice is kept', () async {
    SharedPreferences.setMockInitialValues({UiModeController.relaySettingsKey: relay});
    final first = ProviderContainer();
    final state = await _loaded(first);
    expect(state.mode, UiMode.pc);
    expect(state.pc, isTrue);
    expect(state.web, isFalse);
    final prefs = await SharedPreferences.getInstance();
    for (var i = 0; i < 20 && prefs.getBool(UiModeController.pcOfferedKey) != true; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(prefs.getString(UiModeController.key), 'pc');
    expect(prefs.getBool(UiModeController.pcOfferedKey), isTrue);
    await first.read(uiModeProvider.notifier).set(UiMode.native);
    first.dispose();

    final next = ProviderContainer();
    addTearDown(next.dispose);
    expect((await _loaded(next)).mode, UiMode.native);
  });

  test('a switch made while the store is read stands over the offer, and the offer is not made again', () async {
    SharedPreferences.setMockInitialValues({UiModeController.relaySettingsKey: relay});
    final first = ProviderContainer();
    first.read(uiModeProvider);
    await first.read(uiModeProvider.notifier).set(UiMode.native);
    final prefs = await SharedPreferences.getInstance();
    for (var i = 0; i < 20 && prefs.getBool(UiModeController.pcOfferedKey) != true; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(first.read(uiModeProvider).mode, UiMode.native);
    expect(prefs.getBool(UiModeController.pcOfferedKey), isTrue);
    expect(prefs.getString(UiModeController.key), 'native');
    first.dispose();

    final next = ProviderContainer();
    addTearDown(next.dispose);
    expect((await _loaded(next)).mode, UiMode.native);
  });

  test('incomplete relay settings keep the native home', () async {
    SharedPreferences.setMockInitialValues({
      UiModeController.relaySettingsKey: jsonEncode({'host': 'relay.example', 'user': 'phone'}),
    });
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect((await _loaded(c)).mode, UiMode.native);
  });

  test('a stored web choice stays with complete relay settings', () async {
    SharedPreferences.setMockInitialValues({UiModeController.relaySettingsKey: relay, UiModeController.key: 'web'});
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect((await _loaded(c)).mode, UiMode.web);
  });

  test('a web open request is taken once; a newer one stays', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final open = c.read(webOpenProvider.notifier);
    open.request(const DshWebTarget(sessionId: 'a'));
    final first = c.read(webOpenProvider)!;
    open.request(const DshWebTarget(newSession: true));
    open.taken(first);
    expect(c.read(webOpenProvider)!.target.newSession, isTrue);
    open.taken(c.read(webOpenProvider)!);
    expect(c.read(webOpenProvider), isNull);
  });
}
