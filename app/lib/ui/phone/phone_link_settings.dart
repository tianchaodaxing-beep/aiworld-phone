import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../phone/link/phone_link.dart';
import '../../state/phone_state.dart';
import '../../state/ui_mode_state.dart';
import '../../state/update_state.dart';
import '../share/qr_code.dart';
import '../theme/app_icons.dart';
import 'pc_view_page.dart';

/// Keeps the connector alive across settings and chat routes.
class PhoneLinkHost extends ConsumerStatefulWidget {
  const PhoneLinkHost({super.key});

  @override
  ConsumerState<PhoneLinkHost> createState() => _PhoneLinkHostState();
}

class _PhoneLinkHostState extends ConsumerState<PhoneLinkHost> {
  late final PhoneLink _link;
  late final AppLifecycleListener _lifecycle;
  late final Future<void> Function(String, String, bool Function()) _update = _checkUpdate;
  late final String Function(PhoneLinkStatus) _label = _labelFor;

  String _labelFor(PhoneLinkStatus status) => phoneLinkLabel(appL10n, status);

  @override
  void initState() {
    super.initState();
    _link = ref.read(phoneLinkProvider);
    _link.update = _update;
    _link.label = _label;
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _link.refreshNotification();
        unawaited(_link.loadStandingGrant().catchError((Object _) {}));
      },
    );
    unawaited(_link.start());
  }

  @override
  void dispose() {
    // Switching homes builds the new home's host before this one goes:
    // only what this host set is cleared.
    if (identical(_link.update, _update)) _link.update = null;
    if (identical(_link.label, _label)) _link.label = null;
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkUpdate(String session, String task, bool Function() live) async {
    bool foreground() => mounted && live() && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    Future<bool> permitted() async => foreground() && await _link.nativeLive(session, task) && foreground();
    if (!await permitted() || !mounted) throw StateError('Foreground phone required');
    final controller = ref.read(appUpdateProvider.notifier);
    final phase = await controller.check();
    if (phase == UpdateCheckPhase.upToDate) return;
    if (phase != UpdateCheckPhase.available || !await permitted() || !mounted) {
      throw StateError('No verified installable offer');
    }
    final initial = ref.read(appUpdateProvider);
    if (initial.busy) throw StateError('Another update is in progress');
    if (initial.task != UpdateTaskPhase.ready) await controller.startDownload();
    if (!mounted || ref.read(appUpdateProvider).task != UpdateTaskPhase.ready || !await permitted()) {
      throw StateError('No verified APK ready');
    }
    var authorized = false;
    await controller.installFromPhoneLink(() async => authorized = await permitted());
    if (!mounted ||
        !authorized ||
        ref.read(appUpdateProvider).problem != null ||
        ref.read(appUpdateProvider).task != UpdateTaskPhase.ready) {
      throw StateError('System installer unavailable');
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

String phoneLinkLabel(L10n l10n, PhoneLinkStatus status) => switch (status) {
  PhoneLinkStatus.off => l10n.phoneLinkOff,
  PhoneLinkStatus.connecting => l10n.phoneLinkConnecting,
  PhoneLinkStatus.online => l10n.phoneLinkOnline,
  PhoneLinkStatus.retrying => l10n.phoneLinkRetrying,
  PhoneLinkStatus.screenLocked => l10n.phoneLinkLocked,
  PhoneLinkStatus.idle => l10n.phoneLinkIdle,
  PhoneLinkStatus.configuration => l10n.phoneLinkConfiguration,
  PhoneLinkStatus.fingerprint => l10n.phoneLinkFingerprintMismatch,
};

class PhoneLinkSettings extends ConsumerStatefulWidget {
  const PhoneLinkSettings({super.key});

  @override
  ConsumerState<PhoneLinkSettings> createState() => _PhoneLinkSettingsState();
}

class _PhoneLinkSettingsState extends ConsumerState<PhoneLinkSettings> {
  final _host = TextEditingController();
  final _sshPort = TextEditingController();
  final _user = TextEditingController();
  final _remotePort = TextEditingController();
  final _fingerprint = TextEditingController();
  late final PhoneLink _link;
  bool _ready = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _link = ref.read(phoneLinkProvider);
    unawaited(_load());
  }

  Future<void> _load() async {
    await _link.start();
    if (!mounted) return;
    final config = _link.config;
    _host.text = config.host;
    _sshPort.text = '${config.sshPort}';
    _user.text = config.user;
    _remotePort.text = '${config.remotePort}';
    _fingerprint.text = config.fingerprint;
    setState(() => _ready = true);
    await _action(() async {
      await _link.loadStandingGrant();
      await _link.ensurePublicKey();
    });
  }

  @override
  void dispose() {
    for (final field in [_host, _sshPort, _user, _remotePort, _fingerprint]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _action(Future<void> Function() perform) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      await perform();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.phoneLinkConfiguration)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // The native dialogs change the blocked list. Reload it so a later write from this app
  // does not send back an older copy.
  Future<void> _scopeDialog(Future<void> Function() open) async {
    try {
      await open();
    } finally {
      if (mounted && ref.exists(phoneProvider)) await ref.read(phoneProvider.notifier).refreshPolicies();
    }
  }

  Future<void> _save(bool enabled) => _action(() async {
    final next = PhoneLinkConfig(
      enabled: enabled,
      host: _host.text.trim(),
      sshPort: int.tryParse(_sshPort.text) ?? 0,
      user: _user.text.trim(),
      remotePort: int.tryParse(_remotePort.text) ?? 0,
      fingerprint: _fingerprint.text.trim(),
    );
    if (enabled && next.valid && _link.paired && !_link.config.enabled) {
      await _link.requestNotificationPermission();
    }
    await _link.save(next);
  });

  Future<void> _pair() => _action(() async {
    final l10n = context.l10n;
    if (_link.paired) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.phoneLinkReplaceToken),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.phoneLinkGenerateToken)),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    final token = await _link.pair();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.phoneLinkPairOnce),
        content: SelectableText(token),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonDone))],
      ),
    );
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.phoneLinkTitle)),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListenableBuilder(
              listenable: _link,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SwitchListTile(
                    title: Text(l10n.phoneLinkTitle),
                    subtitle: Text(phoneLinkLabel(l10n, _link.status)),
                    value: _link.config.enabled,
                    onChanged: _busy ? null : (enabled) => unawaited(_save(enabled)),
                  ),
                  SwitchListTile(
                    title: Text(l10n.standingGrantTitle),
                    subtitle: Text(_standingSubtitle(context)),
                    value: _link.standingGranted,
                    onChanged: _busy ? null : (enabled) => unawaited(_action(() => _link.setStandingGrant(enabled))),
                  ),
                  if (_link.standingView == StandingGrantView.paused)
                    _standingButton(l10n.standingGrantResume, _resumeStandingGrant),
                  if (_link.standingView == StandingGrantView.notificationsOff)
                    _standingButton(l10n.standingGrantEnableNotifications, () async {
                      await _link.requestNotificationPermission(openSettings: true);
                      await _link.loadStandingGrant();
                    }),
                  if (_link.standingGranted)
                    _standingButton(l10n.standingGrantRevoke, () => _link.setStandingGrant(false)),
                  ListTile(
                    title: Text(l10n.phoneLinkDenyList),
                    trailing: const Icon(AppIcons.disclosure),
                    onTap: _busy ? null : () => unawaited(_action(() => _scopeDialog(_link.editLinkDenyList))),
                  ),
                  ListTile(
                    title: Text(l10n.phoneLinkConfirmScope),
                    trailing: const Icon(AppIcons.disclosure),
                    onTap: _busy ? null : () => unawaited(_action(() => _scopeDialog(_link.confirmLinkAppScope))),
                  ),
                  ListTile(
                    title: Text(l10n.standingGrantAudit),
                    trailing: const Icon(AppIcons.disclosure),
                    onTap: _busy ? null : () => unawaited(_action(_link.showStandingAudit)),
                  ),
                  ListTile(
                    title: Text(l10n.pcViewTitle),
                    subtitle: Text(l10n.pcViewEntryHint),
                    trailing: const Icon(AppIcons.disclosure),
                    // When 电脑 AI世界 is the home, it is the page underneath:
                    // a second copy would hold a second listener and page.
                    onTap: _busy
                        ? null
                        : ref.read(uiModeProvider).pc
                        ? () => Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst)
                        : () => unawaited(
                            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PcViewPage())),
                          ),
                  ),
                  _field(_host, l10n.phoneLinkHost),
                  _field(_sshPort, l10n.phoneLinkSshPort, number: true),
                  _field(_user, l10n.phoneLinkUser),
                  _field(_remotePort, l10n.phoneLinkRemotePort, number: true),
                  _field(_fingerprint, l10n.phoneLinkFingerprint),
                  const SizedBox(height: 12),
                  if (_link.config.enabled)
                    OutlinedButton(
                      onPressed: _busy ? null : () => unawaited(_save(true)),
                      child: Text(l10n.phoneLinkConnect),
                    ),
                  if (_link.publicKey case final key?) ...[
                    const SizedBox(height: 16),
                    Text(l10n.phoneLinkPublicKey, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    SelectableText(key),
                    const SizedBox(height: 8),
                    Center(
                      child: QrCodeView(data: key, size: 176, quietZone: 4, semanticLabel: l10n.phoneLinkPublicKey),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : () => unawaited(_pair()),
                    child: Text(l10n.phoneLinkGenerateToken),
                  ),
                ],
              ),
            ),
    );
  }

  String _standingSubtitle(BuildContext context) {
    final l10n = context.l10n;
    return switch (_link.standingView) {
      StandingGrantView.active when _link.standingNoExpiry => l10n.standingGrantDefaultSubtitle,
      StandingGrantView.active => l10n.standingGrantTimedUntil(_formatDeadline(context, _link.standingExpiresAt)),
      StandingGrantView.paused => l10n.standingGrantPausedSubtitle,
      StandingGrantView.notificationsOff => l10n.standingGrantNotificationsOffSubtitle,
      StandingGrantView.revoked => l10n.standingGrantRevokedSubtitle,
      StandingGrantView.expired => l10n.standingGrantExpiredSubtitle,
    };
  }

  static String _formatDeadline(BuildContext context, int millis) {
    final at = DateTime.fromMillisecondsSinceEpoch(millis);
    final material = MaterialLocalizations.of(context);
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '${material.formatShortDate(at)} $time';
  }

  Future<void> _resumeStandingGrant() async {
    StandingResumeOutcome outcome;
    try {
      outcome = await _link.resumeStandingGrant();
    } on Object {
      outcome = StandingResumeOutcome.failed;
    }
    if (!mounted || outcome == StandingResumeOutcome.resumed) return;
    final l10n = context.l10n;
    final message = switch (outcome) {
      StandingResumeOutcome.resumed => null,
      StandingResumeOutcome.locked => l10n.standingGrantResumeLocked,
      StandingResumeOutcome.notificationsOff => l10n.standingGrantResumeNotificationsOff,
      StandingResumeOutcome.notActive => l10n.standingGrantResumeNotActive,
      StandingResumeOutcome.saveFailed => l10n.standingGrantResumeSaveFailed,
      StandingResumeOutcome.failed => l10n.standingGrantResumeFailed,
    };
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _standingButton(String label, Future<void> Function() perform) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: OutlinedButton(onPressed: _busy ? null : () => unawaited(_action(perform)), child: Text(label)),
  );

  Widget _field(TextEditingController controller, String label, {bool number = false}) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: controller,
      enabled: !_busy,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly] : null,
      autocorrect: false,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
    ),
  );
}
