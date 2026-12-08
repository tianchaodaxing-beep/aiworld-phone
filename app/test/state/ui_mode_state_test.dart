import 'dart:convert';

import 'package:dsh_app/phone/link/phone_link.dart';
import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/state/ui_mode_state.dart';
import 'package:dsh_app/ui/web/web_target.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<UiModeState> _loaded(ProviderContainer c) async {
  c.read(uiModeProvider);
  for (var i = 0; i < 20 && !c.read(uiModeProvider).loaded; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  return c.read(uiModeProvider);
}

Future<bool?> _relayReady(ProviderContainer c) async {
  c.read(relayReadyProvider);
  for (var i = 0; i < 20 && c.read(relayReadyProvider) == null; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  return c.read(relayReadyProvider);
}

/// A phone link that only holds settings: no channel, no relay.
class _Link extends PhoneLink {
  void announce(PhoneLinkConfig next) {
    config = next;
    loaded = true;
    notifyListeners();
  }

  /// A status change: settings untouched.
  void ping() => notifyListeners();
}

ProviderContainer _android([List<Override> more = const []]) =>
    ProviderContainer(overrides: [operatingSystemProvider.overrideWithValue('android'), ...more]);

void main() {
  final relay = jsonEncode({
    'enabled': true,
    'host': 'relay.example',
    'sshPort': 22,
    'user': 'phone',
    'remotePort': 22410,
    'fingerprint': 'SHA256:${'A' * 43}',
  });

  group('Android opens 电脑 AI世界 on every launch', () {
    for (final stored in <String?>['native', 'web', null]) {
      test('stored ${stored ?? 'nothing (a new install)'}: the first frame is already 电脑 AI世界', () async {
        SharedPreferences.setMockInitialValues({
          UiModeController.relaySettingsKey: relay,
          if (stored != null) UiModeController.key: stored,
        });
        final c = _android();
        addTearDown(c.dispose);
        // Nothing to wait for: no frame of another home before it.
        final state = c.read(uiModeProvider);
        expect(state.loaded, isTrue);
        expect(state.mode, UiMode.pc);
        expect(state.pc, isTrue);
      });
    }

    test('with no relay settings it is 电脑 AI世界 too (the guide shows there)', () {
      SharedPreferences.setMockInitialValues({UiModeController.key: 'native'});
      final c = _android();
      addTearDown(c.dispose);
      expect(c.read(uiModeProvider).mode, UiMode.pc);
    });

    test('a switch in 设置 › 界面 lasts until the app is closed', () async {
      SharedPreferences.setMockInitialValues({UiModeController.relaySettingsKey: relay});
      final first = _android();
      await first.read(uiModeProvider.notifier).set(UiMode.native);
      expect(first.read(uiModeProvider).mode, UiMode.native);
      first.dispose();
      expect((await SharedPreferences.getInstance()).getString(UiModeController.key), 'native');

      final next = _android();
      addTearDown(next.dispose);
      expect(next.read(uiModeProvider).mode, UiMode.pc);
    });

    test('设置 › 界面 always offers it', () async {
      SharedPreferences.setMockInitialValues({});
      final c = _android();
      addTearDown(c.dispose);
      expect(await c.read(pcModeAvailableProvider.future), isTrue);
    });
  });

  group('without the phone link the choice is kept', () {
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

    test('a stored 电脑 AI世界 choice opens it', () async {
      SharedPreferences.setMockInitialValues({UiModeController.key: 'pc'});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect((await _loaded(c)).mode, UiMode.pc);
    });

    test('设置 › 界面 offers 电脑 AI世界 only with complete relay settings', () async {
      SharedPreferences.setMockInitialValues({});
      final none = ProviderContainer();
      addTearDown(none.dispose);
      expect(await none.read(pcModeAvailableProvider.future), isFalse);

      SharedPreferences.setMockInitialValues({UiModeController.relaySettingsKey: relay});
      final ready = ProviderContainer();
      addTearDown(ready.dispose);
      expect(await ready.read(pcModeAvailableProvider.future), isTrue);
    });
  });

  group('relay ready', () {
    test('complete saved settings read as ready', () async {
      SharedPreferences.setMockInitialValues({UiModeController.relaySettingsKey: relay});
      final c = _android([phoneLinkProvider.overrideWithValue(_Link())]);
      addTearDown(c.dispose);
      expect(c.read(relayReadyProvider), isNull);
      expect(await _relayReady(c), isTrue);
    });

    test('incomplete or missing settings read as not ready', () async {
      SharedPreferences.setMockInitialValues({
        UiModeController.relaySettingsKey: jsonEncode({'host': 'relay.example', 'user': 'phone'}),
      });
      final incomplete = _android([phoneLinkProvider.overrideWithValue(_Link())]);
      addTearDown(incomplete.dispose);
      expect(await _relayReady(incomplete), isFalse);

      SharedPreferences.setMockInitialValues({});
      final missing = _android([phoneLinkProvider.overrideWithValue(_Link())]);
      addTearDown(missing.dispose);
      expect(await _relayReady(missing), isFalse);
    });

    test('saving the relay settings flips it at once, and clearing them flips it back', () async {
      SharedPreferences.setMockInitialValues({});
      final link = _Link();
      final c = _android([phoneLinkProvider.overrideWithValue(link)]);
      addTearDown(c.dispose);
      expect(await _relayReady(c), isFalse);
      link.announce(PhoneLinkConfig.fromJson(jsonDecode(relay) as Map<String, Object?>));
      expect(c.read(relayReadyProvider), isTrue);
      link.announce(const PhoneLinkConfig());
      expect(c.read(relayReadyProvider), isFalse);
    });

    test('a phone link that has not loaded yet does not count', () async {
      SharedPreferences.setMockInitialValues({UiModeController.relaySettingsKey: relay});
      final link = _Link();
      final c = _android([phoneLinkProvider.overrideWithValue(link)]);
      addTearDown(c.dispose);
      c.read(relayReadyProvider);
      // Status changes before the settings are read back leave it alone.
      link.ping();
      expect(await _relayReady(c), isTrue);
    });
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
