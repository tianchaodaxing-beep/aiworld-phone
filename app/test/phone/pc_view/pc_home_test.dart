// 电脑 AI世界 as the home keeps what the native home runs besides its pages:
// without the update check and the phone link host, a fix could no longer
// reach a phone whose home it is.

import 'package:dsh_app/links/app_links.dart';
import 'package:dsh_app/ui/phone/pc_home.dart';
import 'package:dsh_app/ui/phone/phone_link_settings.dart';
import 'package:dsh_app/ui/shell/system_entry_host.dart';
import 'package:dsh_app/ui/update/update_launch_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('on Android: the update check, the phone link, links and the share sheet', () {
    expect(PcHome.hostsFor('android').map((w) => w.runtimeType), [
      UpdateLaunchCheck,
      PhoneLinkHost,
      LinkHost,
      SystemEntryHost,
    ]);
  });

  test('elsewhere: no phone link, the rest as on Android', () {
    expect(PcHome.hostsFor('ios').map((w) => w.runtimeType), [UpdateLaunchCheck, LinkHost, SystemEntryHost]);
  });
}
