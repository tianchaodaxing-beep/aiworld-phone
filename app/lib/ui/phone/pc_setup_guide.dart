// 电脑 AI世界 on a phone whose relay is not set up yet: the two steps that
// connect it, and the way to the relay settings. As soon as those settings are
// complete, the home shows the PC's AIWorld instead (lib/ui/phone/pc_home.dart).

import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme/app_icons.dart';
import 'pc_view_page.dart' show PcSettingsButton;
import 'phone_link_settings.dart';

class PcSetupGuide extends StatelessWidget {
  const PcSetupGuide({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const PcSettingsButton(),
        title: Text(l10n.stateUiPc),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            Text(l10n.pcGuideTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(l10n.pcGuideIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 20),
            _Step(icon: AppIcons.link, title: l10n.pcGuideRelayTitle, body: l10n.pcGuideRelayBody),
            const SizedBox(height: 12),
            _Step(icon: AppIcons.qrCode, title: l10n.pcGuidePairTitle, body: l10n.pcGuidePairBody),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('pc-guide-relay'),
              icon: const Icon(AppIcons.link),
              label: Text(l10n.pcGuideOpenRelay),
              onPressed: () => unawaited(
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PhoneLinkSettings())),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(body, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
