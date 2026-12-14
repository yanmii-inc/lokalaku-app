// Magic-link login (TASK-MOB-002): the widget mirrors the AuthUi machine —
// sending shows a spinner, linkSent explains what to do, error surfaces the
// reason and re-enables the button.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_providers.dart';
import '../demo/demo_mode.dart';
import '../l10n/app_localizations.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = ref.watch(authControllerProvider);
    final sending = auth is AuthSending;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.loginTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (auth is AuthLinkSent)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(l10n.magicLinkSent(auth.email)),
              ),
            if (auth is AuthError)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  l10n.authError(auth.message),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            TextField(
              controller: _email,
              decoration: InputDecoration(labelText: l10n.emailLabel),
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              enabled: !sending,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: sending
                  ? null
                  : () =>
                        ref.read(authControllerProvider.notifier).sendMagicLink(_email.text.trim()),
              child: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.sendMagicLink),
            ),
            if (auth is AuthLinkSent)
              TextButton(
                onPressed: () {
                  _email.clear();
                  ref.read(authControllerProvider.notifier).reset();
                },
                child: Text(l10n.useOtherEmail),
              ),
            if (kDemoEntryEnabled) const DemoModeEntryButtons(),
          ],
        ),
      ),
    );
  }
}
