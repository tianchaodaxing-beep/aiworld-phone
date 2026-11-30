// 「我的分享链接」 on 隐私与分享, with how many there are.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HostedLinksSettingsTile extends ConsumerWidget {
  const HostedLinksSettingsTile({super.key, this.tint = 0, this.icon = true});

  /// The hub group's hue.
  final int tint;

  /// False on a secondary page: a plain row.
  final bool icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) => const SizedBox.shrink();
}
