// Magic-link login (TASK-MOB-002): the widget mirrors the AuthUi machine —
// sending shows a spinner, linkSent explains what to do, error surfaces the
// reason and re-enables the button.
//
// TASK-MOB-049: Counterline surfaces, Fraunces display title, pine primary
// action, warm tonal feedback surfaces, and Counterline custom icons.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_providers.dart';
import '../demo/demo_mode.dart';
import '../design_system/design_system.dart';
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
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.loginTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: CounterlineIcon(
                        CounterlineIcons.store,
                        size: 30,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.appTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.headlineLg.copyWith(color: colors.onSurface),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppSurface(
                    radius: AppRadii.xxl,
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (auth is AuthLinkSent) ...[
                          AppSurface(
                            key: const Key('login-link-sent'),
                            tone: AppSurfaceTone.quiet,
                            radius: AppRadii.md,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CounterlineIcon(
                                  CounterlineIcons.checkCircle,
                                  size: 20,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    l10n.magicLinkSent(auth.email),
                                    style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (auth is AuthError) ...[
                          AppSurface(
                            key: const Key('login-error'),
                            tone: AppSurfaceTone.danger,
                            radius: AppRadii.md,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CounterlineIcon(
                                  CounterlineIcons.shield,
                                  size: 20,
                                  color: colors.onErrorContainer,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    l10n.authError(auth.message),
                                    style: AppTypography.bodyMd.copyWith(
                                      color: colors.onErrorContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        Text(
                          l10n.emailLabel,
                          style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextField(
                          controller: _email,
                          decoration: InputDecoration(
                            labelText: l10n.emailLabel,
                            prefixIcon: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: AppSpacing.md,
                                end: AppSpacing.sm,
                              ),
                              child: CounterlineIcon(
                                CounterlineIcons.customers,
                                size: 18,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          enabled: !sending,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppPrimaryButton(
                          key: const Key('login-send'),
                          label: l10n.sendMagicLink,
                          loading: sending,
                          onPressed: sending
                              ? null
                              : () => ref
                                    .read(authControllerProvider.notifier)
                                    .sendMagicLink(_email.text.trim()),
                        ),
                        if (auth is AuthLinkSent) ...[
                          const SizedBox(height: AppSpacing.sm),
                          AppSecondaryButton(
                            key: const Key('login-use-other-email'),
                            label: l10n.useOtherEmail,
                            expand: true,
                            onPressed: () {
                              _email.clear();
                              ref.read(authControllerProvider.notifier).reset();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (kDemoEntryEnabled) const DemoModeEntryButtons(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
