// Business-setup landing for accounts with no membership yet (TASK-MOB-002
// AC2). A name is all it takes: create_business (migration 44) drafts the
// business + owner membership server-side; the membership gate re-routes to
// home as soon as the fresh membership lands (TASK-MOB-003).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/profile_repository.dart';
import '../l10n/app_localizations.dart';

class BusinessSetupScreen extends ConsumerStatefulWidget {
  const BusinessSetupScreen({super.key});

  @override
  ConsumerState<BusinessSetupScreen> createState() =>
      _BusinessSetupScreenState();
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.createBusinessFailed('$e'))),
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.businessSetupTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.businessSetupBody),
            const SizedBox(height: 16),
            TextField(
              key: const Key('setup-name'),
              controller: _name,
              decoration: InputDecoration(labelText: l10n.businessName),
              onSubmitted: (_) => _create(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('setup-create'),
              onPressed: _creating ? null : _create,
              child: Text(l10n.createBusinessButton),
            ),
          ],
        ),
      ),
    );
  }
}
