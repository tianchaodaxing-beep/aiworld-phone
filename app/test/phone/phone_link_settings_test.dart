import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/phone/link/phone_link.dart';
import 'package:dsh_app/ui/phone/phone_link_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePhoneLink extends PhoneLink {
  _FakePhoneLink({bool granted = true, bool noExpiry = true}) {
    standingGranted = granted;
    standingNoExpiry = noExpiry;
  }

  int revokeCalls = 0;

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
}
