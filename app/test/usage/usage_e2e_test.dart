import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/usage/usage_ledger.dart';
import 'package:dsh_app/usage/usage_net.dart';
import 'package:dsh_app/usage/usage_stats.dart';
import 'package:dsh_app/usage/usage_v4_ledger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a cold start and resumes never upload historical v1 or v4 queues', () async {
    final previousBuild = UsageBuild.active;
    UsageBuild.active = true;
    addTearDown(() => UsageBuild.active = previousBuild);

    final yesterday = DateTime(2026, 10, 28);
    final days = UsageLedger()..count(UsageCount.turns, yesterday);
    final daily = UsageV4Ledger()..foreground(yesterday);
    final oldDays = days.encode();
    final oldDaily = daily.encode();
    SharedPreferences.setMockInitialValues({
      UsageStatsController.enabledKey: true,
      UsageStatsController.daysKey: oldDays,
      UsageStatsController.iidKey: 'synthetic-historical-install',
      UsageStatsController.v4LedgerKey: oldDaily,
    });

    var now = yesterday.add(const Duration(days: 1));
    final transport = FakeUsageHttp()..reply = 500;
    VoidCallback? resume;
    final container = ProviderContainer(overrides: [
      ...usageOverrides(clock: () => now, http: transport, onResumes: (callback) => resume = callback),
      operatingSystemProvider.overrideWithValue('android'),
      usageEndpointProvider.overrideWithValue(Uri.https('fixture.invalid', '/usage/v1')),
      usageV4EndpointProvider.overrideWithValue(Uri.https('fixture.invalid', '/usage/v4')),
    ]);
    addTearDown(container.dispose);
    final controller = container.read(usageStatsProvider.notifier);
    await controller.foreground();
    expect(resume, isNotNull);
    expect(container.read(usageStatsProvider).collecting, isFalse);
    expect(controller.observesDaily, isFalse);

    for (var day = 0; day < 3; day++) {
      now = now.add(const Duration(days: 1));
      resume!();
      await controller.foreground();
      await controller.send();
    }
    await controller.setEnabled(true);
    await controller.foreground();
    expect(transport.requests, isEmpty);
    expect(transport.urls, isEmpty);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(UsageStatsController.daysKey), oldDays);
    expect(prefs.getString(UsageStatsController.v4LedgerKey), oldDaily);
    await controller.setEnabled(false);
    expect(prefs.getString(UsageStatsController.daysKey), isNull);
    expect(prefs.getString(UsageStatsController.iidKey), isNull);
    expect(transport.requests, isEmpty);
  });
}
