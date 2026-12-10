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
    this.resumeOutcome = StandingResumeOutcome.resumed,
    this.resumeError,
  }) {
    standingGranted = granted;
    standingNoExpiry = noExpiry;
    standingPaused = paused;
    standingNotificationsOff = notificationsOff;
    standingExpired = expired;
  }

  StandingResumeOutcome resumeOutcome;
  Object? resumeError;
  int revokeCalls = 0;
  int resumeCalls = 0;
  int notificationCalls = 0;
  bool? openedSettings;

  @override
  Future<StandingResumeOutcome> resumeStandingGrant() async {
    resumeCalls++;
    if (resumeError case final error?) throw error;
    if (resumeOutcome == StandingResumeOutcome.resumed) {
      standingPaused = false;
      notifyListeners();
    }
    return resumeOutcome;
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

  test('parseStandingResumeOutcome parses structured native replies and legacy booleans', () {
    expect(
      parseStandingResumeOutcome({'ok': true, 'reason': 'resumed', 'paused': false}),
      StandingResumeOutcome.resumed,
    );
    expect(
      parseStandingResumeOutcome({'ok': true, 'reason': 'not_paused', 'paused': false}),
      StandingResumeOutcome.resumed,
    );
    expect(
      parseStandingResumeOutcome({'ok': true, 'reason': 'resumed', 'paused': true}),
      StandingResumeOutcome.failed,
    );
    expect(
      parseStandingResumeOutcome({'ok': false, 'reason': 'locked', 'paused': true}),
      StandingResumeOutcome.locked,
    );
    expect(
      parseStandingResumeOutcome({'ok': false, 'reason': 'notifications_off', 'paused': false}),
      StandingResumeOutcome.notificationsOff,
    );
    expect(
      parseStandingResumeOutcome({'ok': false, 'reason': 'not_active', 'paused': false}),
      StandingResumeOutcome.notActive,
    );
    expect(
      parseStandingResumeOutcome({'ok': false, 'reason': 'save_failed', 'paused': true}),
      StandingResumeOutcome.saveFailed,
    );
    expect(parseStandingResumeOutcome({'ok': false, 'reason': 'unknown'}), StandingResumeOutcome.failed);
    expect(parseStandingResumeOutcome(true), StandingResumeOutcome.resumed);
    expect(parseStandingResumeOutcome(false), StandingResumeOutcome.failed);
    expect(parseStandingResumeOutcome(null), StandingResumeOutcome.failed);
  });

  test('resolveStandingResume trusts the native reply when the status reload fails', () {
    const resumed = {'ok': true, 'reason': 'resumed', 'paused': false};
    expect(resolveStandingResume(resumed, null), StandingResumeOutcome.resumed);
    expect(resolveStandingResume(resumed, false), StandingResumeOutcome.resumed);
    expect(resolveStandingResume(resumed, true), StandingResumeOutcome.failed);
    expect(
      resolveStandingResume({'ok': false, 'reason': 'locked', 'paused': true}, null),
      StandingResumeOutcome.locked,
    );
    expect(resolveStandingResume(true, null), StandingResumeOutcome.resumed);
    expect(resolveStandingResume(false, null), StandingResumeOutcome.failed);
  });

  testWidgets('failed resume shows explicit reason in Chinese instead of failing silently', (tester) async {
    for (final (outcome, expectedText) in [
      (StandingResumeOutcome.locked, '请先解锁手机再点恢复'),
      (StandingResumeOutcome.saveFailed, '没能保存恢复状态，请重试'),
      (StandingResumeOutcome.notificationsOff, '请先开启通知再点恢复'),
      (StandingResumeOutcome.notActive, '长期授权未开启，请先重新开启'),
      (StandingResumeOutcome.failed, '暂时没能恢复，请重试'),
    ]) {
      final link = _FakePhoneLink(paused: true, resumeOutcome: outcome);
      await tester.pumpWidget(buildApp(link, const Locale('zh')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('恢复'));
      await tester.pumpAndSettle();

      expect(link.resumeCalls, 1);
      expect(find.text(expectedText), findsOneWidget);
      expect(find.text('恢复'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('failed resume and channel error show clear English feedback', (tester) async {
    final locked = _FakePhoneLink(paused: true, resumeOutcome: StandingResumeOutcome.locked);
    await tester.pumpWidget(buildApp(locked, const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();

    expect(find.text('Unlock your phone before resuming.'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    final errored = _FakePhoneLink(paused: true, resumeError: StateError('channel down'));
    await tester.pumpWidget(buildApp(errored, const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();

    expect(find.text('Could not resume right now. Try again.'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
  });
}
