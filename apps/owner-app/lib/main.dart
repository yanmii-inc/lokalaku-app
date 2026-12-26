// App entrypoint (TASK-MOB-001/002). Endpoints always come from the /config
// fetch — never hardcoded (PRD §4.3). Bahasa Indonesia is the default
// locale; a persisted user preference (id/en) overrides it (MOB-002 AC4).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'config.dart';
import 'demo/demo_mode.dart';
import 'design_system/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/config_provider.dart';
import 'services/app_log.dart';
import 'services/invite_link_source.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer(observers: const [ErrorLogProviderObserver()]);
  AppConfig? config;
  try {
    config = await container.read(configProvider.future);
  } catch (_) {
    // No config: boot screen shows retry; the owned API stays unavailable.
  }
  await ensureApiReady(config);
  // Restore the persisted locale before the first frame (MOB-002 AC4).
  await container.read(localeProvider.future).catchError((_) => null);
  // TASK-MOB-011: capture invite deep links at the container level so the
  // app_links channel never runs inside the widget tree (or widget tests).
  container.listen(inviteLinksProvider, (_, next) {
    final uri = next.valueOrNull;
    if (uri == null) return;
    final token = inviteTokenFromUri(uri);
    if (token != null && token.isNotEmpty) {
      container.read(pendingInviteTokenProvider.notifier).state = token;
    }
  });

  runApp(UncontrolledProviderScope(container: container, child: const LokalakuApp()));
}

class LokalakuApp extends ConsumerWidget {
  const LokalakuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configProvider).valueOrNull;
    final savedLocale = ref.watch(localeProvider).valueOrNull;
    final demoSession = ref.watch(demoSessionProvider);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      locale: savedLocale ?? Locale(config?.defaultLocale ?? 'id'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.light,
      // Without config (first run offline) only the boot/retry screen can
      // render, unless demo mode is active.
      home: (apiReady || demoSession != null)
          ? AppRoot(key: ValueKey('root-${demoSession?.generation ?? 0}'))
          : const _BootScreen(),
    );
  }
}

class _BootScreen extends ConsumerWidget {
  const _BootScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configProvider);
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: config.when(
          data: (_) => const SizedBox.shrink(),
          loading: () => const CircularProgressIndicator(),
          error: (e, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.configLoadFailed),
              const SizedBox(height: 12),
              TextButton(onPressed: () => ref.invalidate(configProvider), child: Text(l10n.retry)),
              if (kDemoEntryEnabled) const DemoModeEntryButtons(),
            ],
          ),
        ),
      ),
    );
  }
}
