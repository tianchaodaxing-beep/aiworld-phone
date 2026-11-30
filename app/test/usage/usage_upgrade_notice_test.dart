import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/settings_state.dart';
import 'package:dsh_app/ui/shell/root_gate.dart';
import 'package:dsh_app/ui/shell/usage_upgrade_notice.dart';
import 'package:dsh_app/usage/usage_net.dart';
import 'package:dsh_app/usage/usage_stats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shell/golden_harness.dart';
import 'support.dart';

void main() {
  for (final connected in [false, true]) {
    testWidgets('root gate has no usage upgrade notice (existing install: $connected)', (tester) async {
      final previousBuild = UsageBuild.active;
      UsageBuild.active = true;
      addTearDown(() => UsageBuild.active = previousBuild);
      final transport = FakeUsageHttp();
      SharedPreferences.setMockInitialValues({
        UsageStatsController.enabledKey: connected,
        UsageStatsController.noticedKey: false,
      });

      usePhoneSurface(tester);
      await tester.pumpWidget(goldenApp(
        home: const RootGate(home: Scaffold(body: Text('Fixture home'))),
        brightness: Brightness.light,
        overrides: [
          ...usageOverrides(
            clock: () => DateTime(2026, 10, 30),
            http: transport,
            onResumes: (_) {},
            runtime: const LocalRuntimeState(
              loaded: true,
              status: RuntimeStatus(phase: RuntimePhase.installed, installedVersion: 'r1', bundledVersion: 'r1'),
            ),
          ),
          settingsProvider.overrideWith(
            () => FakeSettings(AppSettings(loaded: true, apiKey: connected ? 'synthetic-test-value' : '')),
          ),
        ],
      ));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('Fixture home'), connected ? findsOneWidget : findsNothing);
      expect(find.byType(UsageUpgradeNotice), findsNothing);
      expect(find.byKey(const ValueKey('usage-upgrade-notice')), findsNothing);
      expect(transport.requests, isEmpty);
      final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
      expect(prefs.getBool(UsageStatsController.noticedKey), isFalse);
    });
  }
}
