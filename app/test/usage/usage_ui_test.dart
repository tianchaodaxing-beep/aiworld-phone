import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/ui/onboarding/welcome_page.dart';
import 'package:dsh_app/ui/settings/privacy_page.dart';
import 'package:dsh_app/ui/settings/usage_stats_section.dart';
import 'package:dsh_app/usage/usage_stats.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine_settings/support.dart' as engine;
import '../shell/golden_harness.dart';
import '../support/english_preview.dart';

void main() {
  for (final locale in [AppLocale.zhCN, AppLocale.en]) {
    for (final platform in ['android', 'ohos']) {
      testWidgets('welcome has no usage opt-in ($locale, $platform)', (tester) async {
        SharedPreferences.setMockInitialValues({UsageStatsController.enabledKey: true});
        usePhoneSurface(tester);
        AppLocale.use(locale);
        addTearDown(() => AppLocale.use(AppLocale.zhCN));
        if (locale == AppLocale.en) useEnglish();
        final page = WelcomePage(onStart: () {});
        await tester.pumpWidget(goldenApp(
          home: locale == AppLocale.en ? inEnglish(page) : page,
          brightness: Brightness.light,
          overrides: [operatingSystemProvider.overrideWithValue(platform)],
        ));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(WelcomePage), findsOneWidget);
        final toggle = find.byKey(const ValueKey('usage-notice-switch'));
        final title = find.text(lookupL10n(locale).usageStatsTitle);
        expect(toggle, findsNothing);
        expect(title, findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final optedIn in [false, true]) {
    testWidgets('privacy settings do not offer usage collection (legacy opt-in: $optedIn)', (tester) async {
      SharedPreferences.setMockInitialValues({UsageStatsController.enabledKey: optedIn});
      await engine.pumpPage(
        tester,
        const PrivacyPage(),
        overrides: engine.engineOverrides(DshClient.withCarrier(engine.FakeSettingsHost())),
      );
      expect(find.byType(PrivacyPage), findsOneWidget);
      expect(find.byType(UsageStatsSection), findsNothing);
      expect(find.text(appL10n.usageStatsTitle), findsNothing);
      expect(find.text(appL10n.usageStatsFooter), findsNothing);
    });
  }
}
