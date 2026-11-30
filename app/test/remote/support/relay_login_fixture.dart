import 'dart:async';

import 'package:dsh_app/ui/remote/relay_login_sheet.dart';
import 'package:dsh_app/ui/remote/remote_screen.dart';
import 'package:flutter/material.dart';

class RelayLoginFixture extends StatelessWidget {
  const RelayLoginFixture({super.key});

  static const emailKey = ValueKey('test-open-retained-relay-login');

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const RemoteScreen(),
      Positioned(
        bottom: 0,
        left: 0,
        child: TextButton(
          key: emailKey,
          onPressed: () => unawaited(showSelfHostedLogin(context)),
          child: const Text('Open retained login sheet'),
        ),
      ),
    ],
  );
}
