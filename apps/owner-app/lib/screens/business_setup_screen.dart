// Business-setup landing for accounts with no membership yet (TASK-MOB-002
// AC2). A name is all it takes: create_business (migration 44) drafts the
// business + owner membership server-side; the membership gate re-routes to
// home as soon as the fresh membership lands (TASK-MOB-003).
//
// TASK-MOB-049: Counterline surfaces, pine primary action and custom icons.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/profile_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';

class BusinessSetupScreen extends ConsumerStatefulWidget {
  const BusinessSetupScreen({super.key});

  @override
  ConsumerState<BusinessSetupScreen> createState() => _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends ConsumerState<BusinessSetupScreen> {
  final _name = TextEditingController();
  bool _creating = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context)!;
    final name = _name.text.trim();
    if (name.isEmpty || _creating) return;
    setState(() => _creating = true);
    try {
      await ref.read(profileRepositoryProvider).createBusiness(name);
      if (!mounted) return;
      await ref.read(membershipControllerProvider.notifier).reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.createBusinessFailed('$e'))));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.businessSetupTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppSurface(
                key: const Key('setup-card'),
                radius: AppRadii.xxl,
                padding: const EdgeInsets.all(AppSpacing.xl),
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
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.businessSetupBody,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.businessName,
                      style: AppTypography.labelMd.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      key: const Key('setup-name'),
                      controller: _name,
                      decoration: InputDecoration(
                        labelText: l10n.businessName,
                        prefixIcon: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.md,
                            end: AppSpacing.sm,
                          ),
                          child: CounterlineIcon(
                            CounterlineIcons.store,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                      ),
                      onSubmitted: (_) => _create(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppPrimaryButton(
                      key: const Key('setup-create'),
                      label: l10n.createBusinessButton,
                      loading: _creating,
                      onPressed: _creating ? null : _create,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
