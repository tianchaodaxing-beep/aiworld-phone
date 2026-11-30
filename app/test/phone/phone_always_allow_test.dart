import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'support.dart';

void main() {
  test('legacy always-allow values have no effect on app policy or policy writes', () {
    final policy = PhonePolicies.fromMap({
      'alwaysAllowEnabled': true,
      'alwaysAllowPackages': ['com.example.legacy'],
      'allowedPackages': ['com.example.selected'],
      'denyPackages': ['com.example.blocked'],
      'confirmMode': 'task',
    });
    expect(policy.alwaysAllowEnabled, isFalse);
    expect(policy.alwaysAllowPackages, isEmpty);
    expect(policy.ruleFor('com.example.legacy'), AppRule.deny);
    expect(policy.ruleFor('com.example.blocked'), AppRule.deny);
    expect(policy.ruleFor('com.example.selected'), AppRule.confirmEachStep);
    expect(policy.toWire(), {
      'denyPackages': ['com.example.blocked'],
      'allowedPackages': ['com.example.selected'],
      'confirmMode': 'task',
    });
  });

  testWidgets('phone settings do not offer an always-allow entry', (tester) async {
    final native = FakePhoneNative(policies: {
      ...defaultPolicies(),
      'alwaysAllowEnabled': true,
      'alwaysAllowPackages': ['com.example.legacy'],
    });
    await pumpPhone(tester, const PhoneControlScreen(), native: native);
    expect(find.text('始终允许', skipOffstage: false), findsNothing);
    expect(find.text('应用名单', skipOffstage: false), findsWidgets);
    expect(native.callsOf('setPolicies'), isEmpty);
  });
}
