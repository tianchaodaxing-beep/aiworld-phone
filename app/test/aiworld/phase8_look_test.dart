// The AI世界 look: the default palette keeps text and buttons readable on light
// and dark, a theme a person saved is never replaced, the star prompt shows the
// app icon, and the Android resources behind the home widget, notifications and
// the accessibility service description carry no retired product names.

import 'dart:io';

import 'package:dsh_app/state/appearance_state.dart';
import 'package:dsh_app/ui/star/star_prompt_dialog.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _ratio(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  final hi = x > y ? x : y;
  final lo = x > y ? y : x;
  return (hi + 0.05) / (lo + 0.05);
}

Future<AppearanceSettings> _loaded(Map<String, Object> saved) async {
  SharedPreferences.setMockInitialValues(saved);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(appearanceProvider);
  for (var i = 0; i < 50 && !container.read(appearanceProvider).loaded; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  return container.read(appearanceProvider);
}

void main() {
  group('default palette contrast (at least 4.5:1)', () {
    for (final dark in [false, true]) {
      test(dark ? 'dark' : 'light', () {
        final theme = dark ? buildDarkTheme() : buildLightTheme();
        final s = theme.colorScheme;
        final pairs = <String, (Color, Color)>{
          'button text on button': (s.onPrimary, s.primary),
          'accent as text or icon on the page': (s.primary, s.surface),
          'text on the page': (s.onSurface, s.surface),
          'text on the accent container': (s.onPrimaryContainer, s.primaryContainer),
        };
        pairs.forEach((name, pair) {
          expect(_ratio(pair.$1, pair.$2), greaterThanOrEqualTo(4.5), reason: name);
        });
      });
    }
  });

  group('a saved theme is never replaced', () {
    test('someone who never chose gets AI世界', () async {
      expect((await _loaded({})).presetId, 'aiworld');
    });

    test('someone who chose the old default keeps it', () async {
      final settings = await _loaded({'appearance.accent_source': 'preset', 'appearance.preset': 'mist'});
      expect(settings.presetId, 'mist');
      expect(AppAccent.preset(settings.presetId), AppAccent.mist);
    });

    test('someone who chose another preset keeps it', () async {
      expect((await _loaded({'appearance.preset': 'amber'})).presetId, 'amber');
    });

    test('the picker lists six, and 雾蓝 only for the people using it', () {
      expect(AppAccent.offered().map((p) => p.id), ['aiworld', 'daiqing', 'dusk', 'turquoise', 'amber', 'graphite']);
      expect(AppAccent.offered(current: 'amber'), AppAccent.offered());
      expect(AppAccent.offered(current: 'mist'), AppAccent.presets);
    });
  });

  test('the star prompt shows the app icon, which is bundled', () {
    expect(StarPromptDialog.asset, 'assets/aiworld/launcher.png');
    expect(File(StarPromptDialog.asset).existsSync(), isTrue);
  });

  group('Android resources', () {
    final res = Directory('android/app/src/main/res');
    final retired = RegExp(r'DSH[ -]?Go|DSH-TUI|DS Bot|Deepy|鲸|Whale girl|想go就Go|Just Go', caseSensitive: false);

    String text(String path) => File('${res.path}/$path').readAsStringSync();

    test('the home widget, its description and its preview carry no retired names', () {
      for (final path in ['values/companion_widget_strings.xml', 'values-zh/companion_widget_strings.xml']) {
        expect(retired.hasMatch(text(path)), isFalse, reason: path);
      }
      expect(text('xml/companion_widget_info.xml'), contains('@string/companion_widget_description'));
    });

    test('notification channels and the lock-screen texts carry no retired names', () {
      for (final path in ['values/i18n_strings.xml', 'values-zh/i18n_strings.xml']) {
        expect(retired.hasMatch(text(path)), isFalse, reason: path);
      }
    });

    test('the accessibility service description carries no retired names', () {
      expect(text('xml/phone_accessibility_service.xml'), contains('@string/phone_a11y_description'));
      for (final path in ['values/phone_a11y_strings.xml', 'values-zh/phone_a11y_strings.xml']) {
        expect(retired.hasMatch(text(path)), isFalse, reason: path);
      }
    });
  });
}
