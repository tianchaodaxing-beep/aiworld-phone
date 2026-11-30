import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/ui/common/risk_notice.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';
import 'support.dart';

Future<void> openPicker(WidgetTester tester) async {
  await tester.ensureVisible(find.text('确认方式'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('确认方式'));
  await tester.pumpAndSettle();
}

Object? sentMode(FakePhoneNative native) => (native.callsOf('setPolicies').single.arguments as Map)['confirmMode'];

void main() {
  testWidgets('the settings picker has two modes and no permanent waiver', (tester) async {
    final h = await pumpPhone(tester, const PhoneControlScreen());
    expect(find.text('每次都询问'), findsOneWidget);
    await openPicker(tester);
    final sheet = find.byType(BottomSheet);
    for (final label in ['每次都询问', '本任务免确认']) {
      expect(find.descendant(of: sheet, matching: find.text(label)), findsOneWidget);
    }
    expect(find.descendant(of: sheet, matching: find.text('始终免确认')), findsNothing);
    expect(h.native!.callsOf('setPolicies'), isEmpty);
  });

  testWidgets('本任务免确认 needs no warning (each task still asks once)', (tester) async {
    final h = await pumpPhone(tester, const PhoneControlScreen());
    await openPicker(tester);
    await tester.tap(find.text('本任务免确认'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(RiskNoticeSheet), findsNothing);
    expect(sentMode(h.native!), 'task');
    expect(find.text('本任务免确认'), findsOneWidget);
  });

  testWidgets('going stricter needs no warning', (tester) async {
    final native = FakePhoneNative(policies: {...defaultPolicies(), 'confirmMode': 'task'});
    await pumpPhone(tester, const PhoneControlScreen(), native: native);
    await openPicker(tester);
    await tester.tap(find.text('每次都询问'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(RiskNoticeSheet), findsNothing);
    expect(sentMode(native), 'ask');
  });

  testWidgets('a waived task says so on its card', (tester) async {
    await pumpPhone(
      tester,
      const PhoneControlScreen(),
      native: FakePhoneNative(status: phoneStatus(a11y: true, taskActive: true, taskApp: '高德地图', taskWaived: true)),
    );
    expect(find.text('正在操作「高德地图」'), findsOneWidget);
    expect(find.text('本任务免确认 · 悬浮条上也能暂停或停止'), findsOneWidget);
  });

  test('wire: unknown or missing modes read as 每次都询问', () {
    expect(PhonePolicies.fromMap({}).confirmMode, PhoneConfirmMode.ask);
    expect(PhonePolicies.fromMap({'confirmMode': 'yolo'}).confirmMode, PhoneConfirmMode.ask);
    expect(PhonePolicies.fromMap({'confirmMode': 'task'}).confirmMode, PhoneConfirmMode.task);
    final p = PhonePolicies.fromMap({
      'denyPackages': ['a.b'],
      'confirmMode': 'always',
    });
    expect(p.withRule('c.d', AppRule.deny).confirmMode, PhoneConfirmMode.ask);
    expect(p.toWire()['confirmMode'], 'ask');
    expect(PhoneConfirmMode.values, [PhoneConfirmMode.ask, PhoneConfirmMode.task]);
  });
}
