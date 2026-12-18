// Opt-in local demo mode controller (TASK-MOB-015).
// Only exposed in debug builds or when explicitly enabled via
// --dart-define=LOKALAKU_DEMO_MODE=true; never active implicitly in release.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'demo_fixtures.dart';

const bool kDemoEntryEnabled = kDebugMode || bool.fromEnvironment('LOKALAKU_DEMO_MODE');

enum DemoRole { owner, staff }

@immutable
class DemoSession {
  const DemoSession({required this.role, required this.store, required this.generation});

  final DemoRole role;
  final DemoFixtureStore store;
  final int generation;

  String get userId => role == DemoRole.owner ? kDemoOwnerUserId : kDemoStaffUserId;
}

class DemoSessionController extends StateNotifier<DemoSession?> {
  DemoSessionController() : super(null);

  int _generation = 0;

  void enter(DemoRole role, {DateTime? now}) {
    _generation++;
    state = DemoSession(
      role: role,
      store: now != null ? DemoFixtureStore.at(now) : DemoFixtureStore(),
      generation: _generation,
    );
  }

  void reset() {
    final current = state;
    if (current == null) return;
    _generation++;
    state = DemoSession(role: current.role, store: DemoFixtureStore(), generation: _generation);
  }

  void exit() {
    state = null;
  }
}

final demoSessionProvider = StateNotifierProvider<DemoSessionController, DemoSession?>(
  (ref) => DemoSessionController(),
);

/// Developer-only entry buttons for entering local demo mode without Supabase.
class DemoModeEntryButtons extends ConsumerWidget {
  const DemoModeEntryButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kDemoEntryEnabled) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 32),
        Text('Local Demo Mode (No Supabase)', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton.icon(
              key: const Key('demo-enter-owner'),
              onPressed: () => ref.read(demoSessionProvider.notifier).enter(DemoRole.owner),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Demo: Owner'),
            ),
            OutlinedButton.icon(
              key: const Key('demo-enter-staff'),
              onPressed: () => ref.read(demoSessionProvider.notifier).enter(DemoRole.staff),
              icon: const Icon(Icons.badge_outlined),
              label: const Text('Demo: Staff'),
            ),
          ],
        ),
      ],
    );
  }
}
