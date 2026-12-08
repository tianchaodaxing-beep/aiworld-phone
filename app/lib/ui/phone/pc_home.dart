// 电脑 AI世界 as the app's home: the PC view, or the setup guide while the
// relay is not set up (lib/state/ui_mode_state.dart, relayReadyProvider), with
// the invisible pieces the native home keeps alive
// (lib/ui/shell/home_shell.dart). Without them the PC home would drop the
// daily update check, the phone link's update and status label, notification
// taps, app links and the share sheet, and a fix could no longer reach the
// phone while this is its home.
//
// What the share sheet sends lands in the native composer's queue. Here no
// composer reads it, and the PC page gets nothing from this app but its own
// address, so shared text goes to the clipboard with a note to paste it into
// AI世界; files cannot reach the page, which says so.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../links/app_links.dart';
import '../../state/android_features.dart' show operatingSystemProvider;
import '../../state/compose_inbox.dart';
import '../../state/ui_mode_state.dart';
import '../notify/chat_alert_host.dart';
import '../shell/system_entry_host.dart';
import '../update/update_launch_check.dart';
import 'pc_setup_guide.dart';
import 'pc_view_page.dart';
import 'phone_link_settings.dart';

class PcHome extends ConsumerWidget {
  const PcHome({super.key, this.page, this.guide});

  /// Stand-ins for the PC page and the setup guide (tests).
  @visibleForTesting
  final Widget? page;
  @visibleForTesting
  final Widget? guide;

  /// What the native home runs besides its pages, on [operatingSystem]; each
  /// draws nothing.
  static List<Widget> hostsFor(String operatingSystem) => [
    // Daily update check + install resume.
    const UpdateLaunchCheck(),
    // The phone link: started here, with the PC's update check and its status label.
    if (operatingSystem == 'android') const PhoneLinkHost(),
    // App links and shared files.
    const LinkHost(),
    // Share sheet, launcher shortcuts, the tile.
    const SystemEntryHost(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(composeInboxProvider, (_, next) {
      // Out of the notification that queued it.
      if (next.isNotEmpty) scheduleMicrotask(() => _takeShared(context, ref));
    });
    // A share that opened the app may be queued before this home is built.
    if (ref.read(composeInboxProvider).isNotEmpty) scheduleMicrotask(() => _takeShared(context, ref));
    final l10n = context.l10n;
    final Widget home = switch (ref.watch(relayReadyProvider)) {
      true => page ?? const PcViewPage(home: true),
      false => guide ?? const PcSetupGuide(),
      // The saved settings are being read: the page's own first frame.
      null => Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false, title: Text(l10n.stateUiPc)),
        body: PcViewPlaceholder(step: l10n.pcViewStepRelay),
      ),
    };
    return ChatAlertHost(
      child: Stack(fit: StackFit.expand, children: [home, ...hostsFor(ref.watch(operatingSystemProvider))]),
    );
  }

  static void _takeShared(BuildContext context, WidgetRef ref) {
    if (!context.mounted) return;
    final inbox = ref.read(composeInboxProvider.notifier);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = context.l10n;
    for (var request = inbox.take(); request != null; request = inbox.take()) {
      if (request.text.trim().isNotEmpty) {
        unawaited(Clipboard.setData(ClipboardData(text: request.text)));
        messenger?.showSnackBar(SnackBar(content: Text(l10n.pcViewSharedText)));
      }
      if (request.attachments.isNotEmpty) {
        messenger?.showSnackBar(SnackBar(content: Text(l10n.pcViewSharedFiles)));
      }
    }
  }
}
