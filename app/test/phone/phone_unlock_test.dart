import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'support.dart';

const _legacyUnlocks = {'systemPages': true, 'secretFields': true, 'ownApp': true};

void main() {
  test('all three legacy unlock flags stay disabled through edits and round trips', () {
    final policy = PhonePolicies.fromMap({'unlocks': _legacyUnlocks});
    for (final next in [
      policy,
      policy.withConfirmMode(PhoneConfirmMode.task),
      policy.withRule('com.example.selected', AppRule.confirmEachStep),
    ]) {
      expect(next.unlocks, isEmpty);
      expect(next.toWire(), isNot(contains('unlocks')));
      expect(PhonePolicies.fromMap(next.toWire()).unlocks, isEmpty);
    }
  });

  testWidgets('phone settings omit the unlock entry even with old native flags', (tester) async {
    final native = FakePhoneNative(policies: {...defaultPolicies(), 'unlocks': _legacyUnlocks});
    await pumpPhone(tester, const PhoneControlScreen(), native: native);
    expect(find.text('解除限制', skipOffstage: false), findsNothing);
    expect(find.text('应用名单', skipOffstage: false), findsWidgets);
    expect(native.callsOf('setPolicies'), isEmpty);
  });
}
