import 'dart:convert';

import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/settings_state.dart';
import 'package:dsh_app/state/update_state.dart';
import 'package:dsh_app/ui/onboarding/appearance_step.dart';
import 'package:dsh_app/ui/onboarding/onboarding_scaffold.dart';
import 'package:dsh_app/ui/onboarding/runtime_setup_page.dart';
import 'package:dsh_app/ui/update/update_sheet.dart';
import 'package:dsh_app/update/release.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:dsh_app/update/version.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../shell/golden_harness.dart';
import '../support/english_preview.dart';
import '../update/support.dart' as update_support;
import '../update/update_golden_test.dart' show FakeUpdate;
import 'parallel_setup_support.dart';

final _feedSources = UpdateSources(
  feeds: [Uri.parse('https://updates.example.com/arm64/update.json')],
  publicKey: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=',
);

final _release = parseGithubRelease(jsonDecode(update_support.fixture('github_release.json')));

AppUpdateState _updateState({
  bool installable = true,
  bool noticeOnly = false,
  UpdateCheckPhase check = UpdateCheckPhase.idle,
  ReleaseInfo? latest,
}) => AppUpdateState(
  loaded: true,
  installable: installable,
  noticeOnly: noticeOnly,
  current: AppVersion.tryParse('1.4.8+1')!,
  flavor: ApkFlavor.arm64,
  check: check,
  latest: latest,
);

const _upgradeBlockedStatus = RuntimeStatus(
  phase: RuntimePhase.error,
  bundledVersion: 'r13-new',
  installedVersion: 'r12-old',
  error: 'runtime_upgrade_blocked:base',
);

class _RecordingRuntime extends FakeRuntime {
  _RecordingRuntime(super.initial);

  final calls = <String>[];

  @override
  Future<void> install() async => calls.add('install');

  @override
  Future<void> installDroppingKept() async => calls.add('drop-kept');
}

void _expectNothingCut(WidgetTester tester, String where) {
  for (final paragraph in tester.allRenderObjects.whereType<RenderParagraph>()) {
    expect(paragraph.didExceedMaxLines, isFalse, reason: '$where: "${paragraph.text.toPlainText()}" is cut');
  }
}

void main() {
  group('RuntimeSetupPage failed view update entry', () {
    Future<({_RecordingRuntime runtime, FakeUpdate update, int Function() remoteTaps})> pumpFailed(
      WidgetTester tester, {
      RuntimeStatus status = _upgradeBlockedStatus,
      UpdateSources? sources,
      FakeUpdate? update,
      VoidCallback? onRemote,
      bool english = false,
      Size size = const Size(390, 844),
      double scale = 1,
    }) async {
      final runtime = _RecordingRuntime(LocalRuntimeState(loaded: true, status: status));
      final fakeUpdate = update ?? FakeUpdate(_updateState(), checkResult: UpdateCheckPhase.upToDate);
      var remotes = 0;
      if (english) useEnglish();
      usePhoneSurface(tester);
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final page = RuntimeSetupPage(
        onDone: () {},
        onRemote: onRemote ?? () => remotes++,
      );
      final overrides = <Override>[
        localRuntimeProvider.overrideWith(() => runtime),
        settingsProvider.overrideWith(() => FakeSettings(const AppSettings(loaded: true))),
        appUpdateProvider.overrideWith(() => fakeUpdate),
        if (sources != null) updateSourcesProvider.overrideWithValue(sources),
      ];
      await tester.pumpWidget(
        goldenApp(
          home: english ? inEnglish(page) : page,
          brightness: Brightness.light,
          overrides: overrides,
        ),
      );
      await tester.pumpAndSettle();
      return (runtime: runtime, update: fakeUpdate, remoteTaps: () => remotes);
    }

    testWidgets('shows 检查更新 when an update feed is configured and invokes checkForUpdates', (tester) async {
      final update = FakeUpdate(_updateState(), checkResult: UpdateCheckPhase.available, checkedRelease: _release);
      final rig = await pumpFailed(tester, sources: _feedSources, update: update);

      final button = find.byKey(const ValueKey('setup-check-updates'));
      expect(button, findsOneWidget);
      expect(find.descendant(of: button, matching: find.text('检查更新')), findsOneWidget);

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(rig.update.calls, ['check']);
      expect(find.byType(UpdateSheet), findsOneWidget);
      expect(find.text('发现新版本'), findsOneWidget);
      expect(rig.runtime.calls, isEmpty);
      expect(rig.remoteTaps(), 0);
    });

    testWidgets('shows up-to-date and unavailable notices via checkForUpdates', (tester) async {
      final upToDate = FakeUpdate(_updateState(), checkResult: UpdateCheckPhase.upToDate);
      await pumpFailed(tester, sources: _feedSources, update: upToDate);

      await tester.tap(find.byKey(const ValueKey('setup-check-updates')));
      await tester.pumpAndSettle();
      expect(upToDate.calls, ['check']);
      expect(find.text('已是最新版本'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      final unavailable = FakeUpdate(_updateState(), checkResult: UpdateCheckPhase.unavailable);
      await pumpFailed(tester, sources: _feedSources, update: unavailable);
      await tester.tap(find.byKey(const ValueKey('setup-check-updates')));
      await tester.pumpAndSettle();
      expect(unavailable.calls, ['check']);
      expect(find.text('暂时检查不了更新，稍后再试'), findsOneWidget);
    });

    testWidgets('hides 检查更新 when there is no update feed', (tester) async {
      await pumpFailed(tester, sources: const UpdateSources());
      expect(find.byKey(const ValueKey('setup-check-updates')), findsNothing);
      expect(find.text('检查更新'), findsNothing);
      expect(find.widgetWithText(FilledButton, '重试'), findsOneWidget);
      expect(find.widgetWithText(TextButton, '改用远程主机'), findsOneWidget);
    });

    testWidgets('hides 检查更新 on iOS even when a feed is configured', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pumpFailed(tester, sources: _feedSources);
      expect(find.byKey(const ValueKey('setup-check-updates')), findsNothing);
      expect(find.text('检查更新'), findsNothing);
    });

    testWidgets('hides 检查更新 when the platform is not checkable', (tester) async {
      final uncheckable = FakeUpdate(_updateState(installable: false, noticeOnly: false));
      await pumpFailed(tester, sources: _feedSources, update: uncheckable);
      expect(find.byKey(const ValueKey('setup-check-updates')), findsNothing);
    });

    testWidgets('hides 检查更新 while installing and keeps existing failed buttons intact', (tester) async {
      await pumpFailed(
        tester,
        status: const RuntimeStatus(phase: RuntimePhase.installing, bundledVersion: 'r13-new'),
        sources: _feedSources,
      );
      expect(find.byKey(const ValueKey('setup-check-updates')), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      final rig = await pumpFailed(tester, sources: _feedSources);
      await tester.tap(find.widgetWithText(FilledButton, '重试'));
      await tester.pump();
      expect(rig.runtime.calls, ['install']);

      await tester.tap(find.widgetWithText(TextButton, '改用远程主机'));
      await tester.pump();
      expect(rig.remoteTaps(), 1);
    });

    testWidgets('disables 检查更新 while a check is already in flight', (tester) async {
      final checking = FakeUpdate(_updateState(check: UpdateCheckPhase.checking));
      await pumpFailed(tester, sources: _feedSources, update: checking);
      final button = tester.widget<OutlinedButton>(find.byKey(const ValueKey('setup-check-updates')));
      expect(button.onPressed, isNull);
    });

    testWidgets('English failed sheet keeps stacked actions and View logs visible on a standard phone', (tester) async {
      await openFailedSheet(tester, sources: _feedSources, english: true);
      expect(find.byKey(const ValueKey('setup-retry')).hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('setup-use-remote')).hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('setup-check-updates')).hitTestable(), findsOneWidget);
      expect(find.text('View logs').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final english in [false, true]) {
      testWidgets('fits on 320 dp with 2x text (${english ? 'en' : 'zh'}) without overflow or clipping', (tester) async {
        await pumpFailed(tester, sources: _feedSources, english: english, size: const Size(320, 568), scale: 2.0);
        final button = find.byKey(const ValueKey('setup-check-updates'));
        expect(button, findsOneWidget);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        _expectNothingCut(tester, 'runtime_setup_failed_${english ? 'en' : 'zh'}');
      });
    }
  });

  group('Setup status sheet _FailedActions update entry', () {
    Future<({UnpackingRuntime runtime, FakeUpdate update, int Function() remoteTaps})> openFailedSheet(
      WidgetTester tester, {
      UpdateSources? sources,
      FakeUpdate? update,
      bool includeRemote = true,
      bool english = false,
      Size size = const Size(390, 844),
      double scale = 1,
    }) async {
      final runtime = UnpackingRuntime(const LocalRuntimeState(loaded: true, status: failedStatus));
      final fakeUpdate = update ?? FakeUpdate(_updateState(), checkResult: UpdateCheckPhase.upToDate);
      var remotes = 0;
      if (english) useEnglish();
      usePhoneSurface(tester);
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final page = OnboardingProgress(
        step: 2,
        steps: 3,
        runtime: true,
        onRemote: includeRemote ? () => remotes++ : null,
        child: AppearanceStepPage(onDone: () {}),
      );
      await tester.pumpWidget(
        goldenApp(
          home: english ? inEnglish(page) : page,
          brightness: Brightness.light,
          overrides: [
            localRuntimeProvider.overrideWith(() => runtime),
            settingsProvider.overrideWith(() => FakeSettings(const AppSettings(loaded: true))),
            appUpdateProvider.overrideWith(() => fakeUpdate),
            ...notifications(enabled: true),
            if (sources != null) updateSourcesProvider.overrideWithValue(sources),
          ],
        ),
      );
      await frames(tester, 4);
      await tester.tap(find.byKey(const ValueKey('setup-capsule')));
      await frames(tester, 6);
      expect(find.byKey(const ValueKey('setup-status-sheet')), findsOneWidget);
      return (runtime: runtime, update: fakeUpdate, remoteTaps: () => remotes);
    }

    testWidgets('shows 检查更新 in _FailedActions and opens UpdateSheet via checkForUpdates', (tester) async {
      final update = FakeUpdate(_updateState(), checkResult: UpdateCheckPhase.available, checkedRelease: _release);
      final rig = await openFailedSheet(tester, sources: _feedSources, update: update);

      final checkButton = find.byKey(const ValueKey('setup-check-updates'));
      expect(checkButton, findsOneWidget);
      expect(find.descendant(of: checkButton, matching: find.text('检查更新')), findsOneWidget);

      await tester.tap(checkButton);
      await frames(tester, 6);

      expect(rig.update.calls, ['check']);
      expect(find.byType(UpdateSheet), findsOneWidget);
      expect(find.text('发现新版本'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows 检查更新 when onRemote is null and keeps retry working', (tester) async {
      final rig = await openFailedSheet(tester, sources: _feedSources, includeRemote: false);
      expect(find.byKey(const ValueKey('setup-use-remote')), findsNothing);
      expect(find.byKey(const ValueKey('setup-check-updates')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('setup-retry')));
      await tester.pump();
      expect(rig.runtime.calls, ['install']);
    });

    testWidgets('keeps 改用远程主机 behaviour unchanged alongside 检查更新', (tester) async {
      final rig = await openFailedSheet(tester, sources: _feedSources, includeRemote: true);
      expect(find.byKey(const ValueKey('setup-check-updates')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('setup-use-remote')));
      await frames(tester, 4);
      expect(rig.remoteTaps(), 1);
    });

    testWidgets('hides 检查更新 when no feed or on iOS', (tester) async {
      await openFailedSheet(tester, sources: const UpdateSources());
      expect(find.byKey(const ValueKey('setup-check-updates')), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await openFailedSheet(tester, sources: _feedSources);
      expect(find.byKey(const ValueKey('setup-check-updates')), findsNothing);
    });

    testWidgets('English failed sheet keeps stacked actions and View logs visible on a standard phone', (tester) async {
      await openFailedSheet(tester, sources: _feedSources, english: true);
      expect(find.byKey(const ValueKey('setup-retry')).hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('setup-use-remote')).hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('setup-check-updates')).hitTestable(), findsOneWidget);
      expect(find.text('View logs').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final english in [false, true]) {
      testWidgets('sheet fits on 320 dp with 2x text (${english ? 'en' : 'zh'}) without overflow or clipping', (
        tester,
      ) async {
        await openFailedSheet(tester, sources: _feedSources, english: english, size: const Size(320, 568), scale: 2.0);
        final button = find.byKey(const ValueKey('setup-check-updates'));
        expect(button, findsOneWidget);
        await tester.ensureVisible(button);
        await frames(tester, 3);
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        _expectNothingCut(tester, 'setup_status_sheet_failed_${english ? 'en' : 'zh'}');
      });
    }
  });
}
