import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/state/star_prompt.dart';
import 'package:dsh_app/usage/usage_net.dart';
import 'package:dsh_app/usage/usage_stats.dart';

class _UsageRecorder implements UsageHttp {
  var calls = 0;

  @override
  Future<int> post(Uri url, String json, {Duration timeout = const Duration(seconds: 10)}) async {
    calls++;
    return 204;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('usage and daily activity never post, even with a legacy opt-in', () async {
    SharedPreferences.setMockInitialValues({UsageStatsController.enabledKey: true});
    final http = _UsageRecorder();
    final container = ProviderContainer(overrides: [usageHttpProvider.overrideWithValue(http)]);
    addTearDown(container.dispose);

    final controller = container.read(usageStatsProvider.notifier);
    await controller.foreground();
    await controller.send();
    expect(http.calls, 0);
    expect(container.read(usageStatsProvider).collecting, isFalse);
    expect(controller.observesDaily, isFalse);
    expect(usageEndpoint, isNull);
    expect(usageV4Endpoint, isNull);
    expect(starPromptEnabled, isFalse);
  });

  test('unknown apps are denied; built-ins and user additions are distinct', () {
    final policies = PhonePolicies.fromMap({
      'allowedPackages': ['example.user.allowed'],
      'alwaysAllowPackages': ['example.old.allowed'],
      'defaults': {'builtInPackages': ['example.system.calendar', 'example.system.clock']},
    });
    expect(policies.ruleFor('example.old.allowed'), AppRule.deny);
    expect(policies.ruleFor('example.unknown'), AppRule.deny);
    expect(policies.ruleFor('example.system.calendar'), AppRule.normal);
    expect(policies.ruleFor('example.system.clock'), AppRule.normal);
    expect(policies.ruleFor('example.user.allowed'), AppRule.confirmEachStep);
    expect(policies.withRule('example.system.calendar', AppRule.deny).ruleFor('example.system.calendar'), AppRule.deny);
  });

  test('built-in blocked apps cannot be edited or sent as custom selections', () {
    final policies = PhonePolicies.fromMap({
      'defaults': {
        'denyPackages': ['example.financial'],
      },
      'allowedPackages': ['example.financial'],
    });
    expect(policies.ruleFor('example.financial'), AppRule.deny);
    expect(policies.withRule('example.financial', AppRule.normal), same(policies));
    expect(policies.toWire()['denyPackages'], isEmpty);
  });

  test('previous always/escape settings cannot survive transport', () {
    final policies = PhonePolicies.fromMap({
      'confirmMode': 'always',
      'alwaysAllowEnabled': true,
      'unlocks': {'systemPages': true, 'secretFields': true, 'ownApp': true},
      'localOcrEnabled': true,
    });
    expect(PhoneConfirmMode.values, [PhoneConfirmMode.ask, PhoneConfirmMode.task]);
    expect(policies.confirmMode, PhoneConfirmMode.ask);
    expect(policies.alwaysAllowEnabled, isFalse);
    expect(policies.unlocks, isEmpty);
    expect(policies.localOcrEnabled, isFalse);
    expect(policies.toWire().keys, isNot(contains('unlocks')));
    expect(policies.toWire().keys, isNot(contains('alwaysAllowEnabled')));
  });
}
