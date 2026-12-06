// 电脑 AI世界 as the app's home (设置 › 界面): the PC view, with the invisible
// pieces the native home keeps alive (lib/ui/shell/home_shell.dart). Without
// them the PC home would drop the daily update check, the phone link's update
// and status label, notification taps, app links and the share sheet, and a
// fix could no longer reach the phone while this is its home.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../links/app_links.dart';
import '../../state/android_features.dart' show operatingSystemProvider;
import '../notify/chat_alert_host.dart';
import '../shell/system_entry_host.dart';
import '../update/update_launch_check.dart';
import 'pc_view_page.dart';
import 'phone_link_settings.dart';

class PcHome extends ConsumerWidget {
  const PcHome({super.key, this.page});

  /// Stand-in for the PC page (tests).
  @visibleForTesting
  final Widget? page;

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
  Widget build(BuildContext context, WidgetRef ref) => ChatAlertHost(
    child: Stack(
      fit: StackFit.expand,
      children: [page ?? const PcViewPage(home: true), ...hostsFor(ref.watch(operatingSystemProvider))],
    ),
  );
}
