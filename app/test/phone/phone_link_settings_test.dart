import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/phone/link/phone_link.dart';
import 'package:dsh_app/ui/phone/phone_link_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePhoneLink extends PhoneLink {
  _FakePhoneLink({
    bool granted = true,
    bool noExpiry = true,
    bool paused = false,
    bool notificationsOff = false,
    bool expired = false,
  }) {
    standingGranted = granted;
    standingNoExpiry = noExpiry;
    standingPaused = paused;
    standingNotificationsOff = notificationsOff;
    standingExpired = expired;
  }

  int revokeCalls = 0;
  int resumeCalls = 0;
  int notificationCalls = 0;
  bool? openedSettings;

  @override
  Future<void> resumeStandingGrant() async {
    resumeCalls++;
    standingPaused = false;
    notifyListeners();
  }

  @override
  Future<void> requestNotificationPermission({bool openSettings = false}) async {
    notificationCalls++;
    openedSettings = openSettings;
  }

  @override
  Future<void> start() async {
    loaded = true;
  }

  @override
  Future<void> loadStandingGrant() async {}

  @override
  Future<String> ensurePublicKey() async => 'ssh-ed25519 AAAA test';

  @override
  Future<void> setStandingGrant(bool enabled) async {
    if (!enabled) {
      revokeCalls++;
      standingGranted = false;
      notifyListeners();
    }
  }
}

void main() {
  Widget buildApp(PhoneLink link, Locale locale) => ProviderScope(
    overrides: [phoneLinkProvider.overrideWithValue(link)],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: const PhoneLinkSettings(),
    ),
  );

  testWidgets('Chinese settings clearly show default-allow status and one-tap revoke', (tester) async {
    final link = _FakePhoneLink(granted: true, noExpiry: true);
    await tester.pumpWidget(buildApp(link, const Locale('zh')));
    await tester.pumpAndSettle();

    expect(find.text('默认全部应用允许，不过期'), findsOneWidget);
    expect(find.text('撤销长期授权'), findsOneWidget);

    await tester.tap(find.text('撤销长期授权'));
    await tester.pumpAndSettle();

    expect(link.revokeCalls, 1);
    expect(find.text('撤销长期授权'), findsNothing);
    expect(find.text('已撤销，外部调用将逐次弹窗确认'), findsOneWidget);
  });

  testWidgets('English settings clearly show default-allow status and one-tap revoke', (tester) async {
    final link = _FakePhoneLink(granted: true, noExpiry: true);
    await tester.pumpWidget(buildApp(link, const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('All apps allowed by default, no expiry'), findsOneWidget);
    expect(find.text('Revoke long-term authorization'), findsOneWidget);
  });

  testWidgets('paused link says so and resumes through the resume path', (tester) async {
    final link = _FakePhoneLink(paused: true);
    await tester.pumpWidget(buildApp(link, const Locale('zh')));
    await tester.pumpAndSettle();

    expect(find.text('手机链路已暂停'), findsOneWidget);
    expect(find.text('默认全部应用允许，不过期'), findsNothing);
    expect(find.text('恢复'), findsOneWidget);

    await tester.tap(find.text('恢复'));
    await tester.pumpAndSettle();

    expect(link.resumeCalls, 1);
    expect(find.text('恢复'), findsNothing);
    expect(find.text('默认全部应用允许，不过期'), findsOneWidget);
  });

  testWidgets('notifications off says default access is not active and offers to turn them on', (tester) async {
    final link = _FakePhoneLink(granted: false, notificationsOff: true);
    await tester.pumpWidget(buildApp(link, const Locale('zh')));
    await tester.pumpAndSettle();

    expect(find.text('通知没开，默认授权不生效，外部操作会逐次弹窗'), findsOneWidget);
    expect(find.text('已撤销，外部调用将逐次弹窗确认'), findsNothing);
    expect(find.text('撤销长期授权'), findsNothing);

    await tester.tap(find.text('去开启通知'));
    await tester.pumpAndSettle();
    expect(link.notificationCalls, 1);
    expect(link.openedSettings, isTrue);
  });

  testWidgets('expired timed grant says expired, not revoked', (tester) async {
    final link = _FakePhoneLink(granted: false, expired: true);
    await tester.pumpWidget(buildApp(link, const Locale('zh')));
    await tester.pumpAndSettle();

    expect(find.text('已到期，外部调用将逐次弹窗确认'), findsOneWidget);
    expect(find.text('已撤销，外部调用将逐次弹窗确认'), findsNothing);
    expect(find.text('撤销长期授权'), findsNothing);
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'AI世界长期授权')).value, isFalse);
  });

  testWidgets('English settings show the paused, notifications-off and expired states', (tester) async {
    for (final (link, text) in [
      (_FakePhoneLink(paused: true), 'Phone link paused'),
      (
        _FakePhoneLink(granted: false, notificationsOff: true),
        'Notifications are off, so default access is not active and each external action asks first',
      ),
      (_FakePhoneLink(granted: false, expired: true), 'Expired; external calls ask for confirmation'),
    ]) {
      await tester.pumpWidget(buildApp(link, const Locale('en')));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
