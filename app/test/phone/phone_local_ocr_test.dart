import 'dart:async';

import 'package:dsh_app/state/phone_state.dart';
import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'support.dart';

Widget policyProbe() => Consumer(
  builder: (context, ref, child) {
    ref.watch(phoneProvider);
    return const Scaffold();
  },
);

FakePhoneNative ocrNative() => FakePhoneNative(policies: {...defaultPolicies(), 'localOcrEnabled': true});

void main() {
  test('phase one OCR is fixed off for all wire values and stays out of ordinary writes', () {
    for (final value in <Object?>[null, 0, 1, 'true', {}, [], true, false]) {
      final policies = PhonePolicies.fromMap({'localOcrEnabled': value});
      expect(policies.localOcrEnabled, isFalse);
      expect(policies.withRule('example.app', AppRule.deny).localOcrEnabled, isFalse);
      expect(policies.withConfirmMode(PhoneConfirmMode.ask).localOcrEnabled, isFalse);
      expect(policies.withUnlock(PhoneUnlock.ownApp, true).localOcrEnabled, isFalse);
      expect(policies.toWire().containsKey('localOcrEnabled'), isFalse);
      expect(policies.withLocalOcrEnabled(null).localOcrEnabled, isNull);
    }
    expect(PhonePolicies.fromMap({}).localOcrEnabled, isFalse);
  });

  for (final accepted in [true, false]) {
    for (final readable in [true, false]) {
      testWidgets('write $accepted/read $readable preserves receipt independently', (tester) async {
        final native = ocrNative();
        await pumpPhone(tester, policyProbe(), native: native);
        expect(native.methods, ['status', 'getPolicies', 'actionLog']);
        native.calls.clear();
        native.onSetPolicies = (args) async {
          expect(args, {'localOcrEnabled': true});
          return accepted;
        };
        native.onGetPolicies = () async => readable ? {...defaultPolicies(), 'localOcrEnabled': true} : null;
        final result = containerOf(tester).read(phoneProvider.notifier).setLocalOcrEnabled(true);
        await settlePhone(tester);
        expect(await result, accepted);
        expect(phoneOf(tester).policies!.localOcrEnabled, readable ? isFalse : isNull);
        expect(native.methods, ['setPolicies', 'getPolicies']);
      });
    }
  }

  testWidgets('save waits for a new read after the write ACK', (tester) async {
    final native = ocrNative();
    await pumpPhone(tester, policyProbe(), native: native);
    expect(native.methods, ['status', 'getPolicies', 'actionLog']);
    native.calls.clear();
    final write = Completer<bool>();
    final read = Completer<Map<String, Object?>?>();
    native.onSetPolicies = (_) => write.future;
    native.onGetPolicies = () => read.future;
    var completed = false;
    final result = containerOf(tester).read(phoneProvider.notifier).setLocalOcrEnabled(false).then((value) {
      completed = true;
      return value;
    });
    await settlePhone(tester);
    expect(native.methods, ['setPolicies']);
    expect(completed, isFalse);
    write.complete(true);
    await settlePhone(tester);
    expect(native.methods, ['setPolicies', 'getPolicies']);
    expect(completed, isFalse);
    read.complete({...defaultPolicies(), 'localOcrEnabled': false});
    await settlePhone(tester);
    expect(await result, isTrue);
    expect(phoneOf(tester).policies!.localOcrEnabled, isFalse);
  });

  testWidgets('failed refresh clears only OCR knowledge', (tester) async {
    final native = ocrNative();
    await pumpPhone(tester, policyProbe(), native: native);
    final previous = phoneOf(tester).policies!;
    native.onGetPolicies = () async => null;
    final refresh = containerOf(tester).read(phoneProvider.notifier).refreshPolicies();
    await settlePhone(tester);
    await refresh;
    expect(phoneOf(tester).policies!.localOcrEnabled, isNull);
    expect(phoneOf(tester).policies!.denyPackages, previous.denyPackages);
    expect(phoneOf(tester).policies!.confirmMode, previous.confirmMode);
    expect(phoneOf(tester).policies!.unlocks, previous.unlocks);
  });

  for (final wireValue in <bool?>[true, false, null]) {
    testWidgets('OCR and its old privacy row stay hidden for wire value $wireValue', (tester) async {
      final native = FakePhoneNative(policies: {...defaultPolicies(), 'localOcrEnabled': wireValue});
      await pumpPhone(tester, const PhoneControlScreen(), native: native);
      await openPhoneFold(tester, 'phone-more-options');

      expect(phoneOf(tester).policies?.localOcrEnabled, isFalse);
      expect(find.byKey(const ValueKey('phone-local-ocr-switch')), findsNothing);
      expect(find.byKey(const ValueKey('phone-local-ocr-privacy')), findsNothing);
      expect(find.text(appL10n.phoneLocalOcrTitle), findsNothing);
      expect(find.text(appL10n.phoneLocalOcrSummary), findsNothing);
      expect(find.text(appL10n.phoneLocalOcrDisclosure), findsNothing);
      expect(find.text(appL10n.phoneLocalOcrDetails), findsNothing);
      expect(find.text(appL10n.phoneLocalOcrUnknown), findsNothing);
      expect(native.callsOf('setPolicies'), isEmpty);
    });
  }
}
