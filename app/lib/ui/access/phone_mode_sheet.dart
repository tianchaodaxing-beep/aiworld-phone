import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../state/phone_state.dart';
import '../common/app_sheet.dart';
import '../common/list_page_row.dart';
import '../phone/phone_control_screen.dart' show PhoneConfirmModeText;
import '../theme/app_icons.dart';

const phoneModeChoices = [PhoneConfirmMode.ask, PhoneConfirmMode.task];

Future<PhoneConfirmMode?> showPhoneModeSheet(BuildContext context) => showAppSheet<PhoneConfirmMode>(
  context,
  isScrollControlled: true,
  builder: (_) => const PhoneModeSheet(),
);

class PhoneModeSheet extends StatefulWidget {
  const PhoneModeSheet({super.key});

  @override
  State<PhoneModeSheet> createState() => _PhoneModeSheetState();
}

class _PhoneModeSheetState extends State<PhoneModeSheet> {
  PhoneConfirmMode? _picked;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(context.l10n.phoneModeTitle),
        SheetGroup(
          key: const ValueKey('phone-mode-choices'),
          children: [
            for (final mode in phoneModeChoices)
              ListPageRow(
                title: mode.label,
                subtitle: mode.detail,
                icon: mode.icon,
                chevron: false,
                trailing: mode == _picked ? const Icon(AppIcons.selected) : null,
                onTap: () => setState(() => _picked = mode),
              ),
        ]),
        Padding(
          padding: const EdgeInsets.all(kSheetGutter),
          child: FilledButton(
            onPressed: _picked == null ? null : () => Navigator.pop(context, _picked),
            child: Text(context.l10n.commonConfirm),
          ),
        ),
      ],
    ),
  );
}
