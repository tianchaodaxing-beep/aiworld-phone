import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/state/android_features.dart';
import 'package:dsh_app/usage/usage_net.dart';
import 'package:dsh_app/usage/usage_stats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final previousBuild = UsageBuild.active;
  tearDown(() => UsageBuild.active = previousBuild);

  for (final platform in ['android', 'ohos']) {
    for (final legacyOptIn in [false, true]) {
      test('$platform does not collect, even with legacy opt-in: $legacyOptIn', () async {
        UsageBuild.active = true;
        SharedPreferences.setMockInitialValues({
          if (legacyOptIn) UsageStatsController.enabledKey: true,
        });
        final transport = FakeUsageHttp();
        final phone = FakePhone();
        addTearDown(phone.pushes.close);
        var now = DateTime(2026, 10, 28);
        final container = ProviderContainer(overrides: [
          ...usageOverrides(clock: () => now, http: transport, onResumes: (_) {}, phone: phone, engine: 'direct'),
          operatingSystemProvider.overrideWithValue(platform),
        ]);
        addTearDown(container.dispose);

        final controller = container.read(usageStatsProvider.notifier);
        await controller.foreground();
        expect(container.read(usageStatsProvider).loaded, isTrue);
        expect(container.read(usageStatsProvider).collecting, isFalse);
        expect(controller.observesDaily, isFalse);
        expect(controller.observesChatLogUsage, isFalse);
        expect(container.read(usageEndpointProvider), isNull);
        expect(container.read(usageV4EndpointProvider), isNull);

        phone.pushes.add(const PhoneStatus(task: PhoneTaskStatus(id: 1, active: true)));
        controller.count(UsageCount.turns);
        now = now.add(const Duration(days: 1));
        await controller.foreground();
        await controller.send();
        expect(transport.requests, isEmpty);
        final stored = await SharedPreferences.getInstance();
        for (final key in [UsageStatsController.daysKey, UsageStatsController.iidKey, UsageStatsController.v4LedgerKey]) {
          expect(stored.containsKey(key), isFalse, reason: key);
        }
      });
    }
  }

  test('phoneTaskStarted: a new number or active again', () {
    const idle = PhoneTaskStatus();
    expect(phoneTaskStarted(idle, const PhoneTaskStatus(active: true)), isTrue);
    expect(phoneTaskStarted(const PhoneTaskStatus(active: true), const PhoneTaskStatus(active: true)), isFalse);
    expect(
      phoneTaskStarted(const PhoneTaskStatus(id: 1, active: true), const PhoneTaskStatus(id: 2, active: true)),
      isTrue,
    );
    expect(phoneTaskStarted(const PhoneTaskStatus(id: 1, active: true), const PhoneTaskStatus(id: 1)), isFalse);
  });

}
