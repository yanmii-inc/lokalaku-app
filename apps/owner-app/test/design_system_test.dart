// Counterline design-system tests (TASK-MOB-044 AC1–AC4): light/dark token
// values, spacing/radii/motion, bundled typography with tabular numerals,
// custom stroke icons, and primitive interactive/disabled/error states.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/design_system/design_system.dart';

Future<void> _pump(WidgetTester tester, Widget child, {ThemeData? theme}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light(),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  test('light theme exposes all Counterline tokens and Material 3 defaults', () {
    final theme = AppTheme.light();
    const tokens = CounterlineColors.light;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, const Color(0xFF0E4D36));
    expect(theme.colorScheme.onPrimary, const Color(0xFFFFFDF9));
    expect(theme.colorScheme.primaryContainer, const Color(0xFF19694B));
    expect(theme.colorScheme.onPrimaryContainer, const Color(0xFFD8F3E5));
    expect(theme.colorScheme.secondary, const Color(0xFFB85014));
    expect(theme.colorScheme.secondaryContainer, const Color(0xFFFCEAD9));
    expect(theme.colorScheme.onSecondaryContainer, const Color(0xFF6E2B07));
    expect(theme.colorScheme.tertiary, const Color(0xFF6B2D38));
    expect(theme.colorScheme.error, const Color(0xFFC82333));
    expect(theme.colorScheme.surface, tokens.surface);
    expect(theme.colorScheme.onSurface, const Color(0xFF191C19));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF5F2EB));
    expect(theme.colorScheme.surfaceContainerLowest, const Color(0xFFFFFDF9));
    expect(theme.colorScheme.surfaceContainerLow, const Color(0xFFECE8DF));
    expect(theme.colorScheme.surfaceContainer, const Color(0xFFE3DED3));
    expect(theme.colorScheme.surfaceContainerHigh, const Color(0xFFDAD4C7));
    expect(theme.colorScheme.surfaceContainerHighest, const Color(0xFFCFC8B9));
    expect(tokens.surfaceVariant, const Color(0xFFDDE7DF));
    expect(CounterlineColors.verified, const Color(0xFF0E5A3E));
    expect(CounterlineColors.warning, const Color(0xFFB85014));
    expect(CounterlineColors.success, const Color(0xFF0E5A3E));
    expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w600);
    expect(theme.textTheme.titleMedium?.fontFamily, 'Plus Jakarta Sans');
    expect(theme.textTheme.displayLarge?.fontFamily, 'Fraunces');
    expect(theme.appBarTheme.elevation, AppElevation.flat);
    expect(
      theme.filledButtonTheme.style?.minimumSize?.resolve(<WidgetState>{}),
      const Size(48, 48),
    );
    expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
  });

  test('dark theme exposes the Counterline dark palette', () {
    final theme = AppTheme.dark();
    const tokens = CounterlineColors.dark;

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF111412));
    expect(theme.colorScheme.primary, const Color(0xFF93D5AE));
    expect(theme.colorScheme.onPrimary, const Color(0xFF003822));
    expect(theme.colorScheme.primaryContainer, const Color(0xFF1B5E3F));
    expect(theme.colorScheme.secondary, const Color(0xFFFFB77D));
    expect(theme.colorScheme.onSecondary, const Color(0xFF4D2600));
    expect(theme.colorScheme.secondaryContainer, const Color(0xFF6E3900));
    expect(theme.colorScheme.tertiary, const Color(0xFFFFB3B5));
    expect(theme.colorScheme.error, const Color(0xFFFFB4AB));
    expect(theme.colorScheme.surface, const Color(0xFF111412));
    expect(theme.colorScheme.onSurface, const Color(0xFFE1E3DE));
    expect(theme.colorScheme.surfaceContainerLowest, const Color(0xFF0B0F0C));
    expect(theme.colorScheme.surfaceContainerLow, const Color(0xFF191C1A));
    expect(theme.colorScheme.surfaceContainer, const Color(0xFF1D201E));
    expect(theme.colorScheme.surfaceContainerHigh, const Color(0xFF272B28));
    expect(theme.colorScheme.surfaceContainerHighest, const Color(0xFF323633));
    expect(tokens.surfaceVariant, const Color(0xFF404942));
    expect((theme.cardTheme.color), const Color(0xFF0B0F0C));
    expect(theme.textTheme.bodyMedium?.color, const Color(0xFFE1E3DE));
  });

  test('spacing, radii, elevation, and motion tokens match Counterline', () {
    expect(AppSpacing.unit, 4);
    expect(AppSpacing.xs, 4);
    expect(AppSpacing.sm, 8);
    expect(AppSpacing.md, 12);
    expect(AppSpacing.lg, 16);
    expect(AppSpacing.xl, 24);
    expect(AppSpacing.section, 32);
    expect(AppSpacing.gutterXs, 4);
    expect(AppSpacing.gutterSm, 8);
    expect(AppSpacing.gutterMd, 12);
    expect(AppSpacing.gutterLg, 16);
    expect(AppSpacing.gutterXl, 24);

    expect(AppRadii.sm, 4);
    expect(AppRadii.md, 8);
    expect(AppRadii.lg, 10);
    expect(AppRadii.xl, 12);
    expect(AppRadii.xxl, 16);
    expect(AppRadii.full, 9999);
    expect(AppRadii.button, 8);
    expect(AppRadii.card, 10);
    expect(AppRadii.bubble, 12);
    expect(AppRadii.sheet, 16);

    expect(AppElevation.flat, 0);
    expect(AppElevation.floating, 3);

    expect(AppMotion.stateChange, const Duration(milliseconds: 100));
    expect(AppMotion.surfaceEnter, const Duration(milliseconds: 220));
    expect(AppMotion.surfaceExit, const Duration(milliseconds: 150));
  });

  test('typography scale bundles Counterline families with tabular figures', () {
    expect(AppTypography.displayLg.fontFamily, 'Fraunces');
    expect(AppTypography.displayLgMobile.fontFamily, 'Fraunces');
    expect(AppTypography.headlineLg.fontFamily, 'Fraunces');
    expect(AppTypography.bodyLg.fontFamily, 'Plus Jakarta Sans');
    expect(AppTypography.labelMd.fontFamily, 'Plus Jakarta Sans');
    expect(AppTypography.monoMd.fontFamily, 'Source Code Pro');
    expect(AppTypography.monoSm.fontFamily, 'Source Code Pro');

    for (final style in [
      AppTypography.displayLg,
      AppTypography.displayLgMobile,
      AppTypography.monoMd,
      AppTypography.monoSm,
    ]) {
      expect(
        style.fontFeatures?.any((f) => f.feature == 'tnum') ?? false,
        isTrue,
        reason: 'style ${style.fontFamily} should enable tabular numerals',
      );
    }
    expect(AppTypography.monoMd.fontSize, 13);
    expect(AppTypography.monoSm.fontSize, 11);
    expect(AppTypography.displayLg.fontSize, 36);
    expect(AppTypography.displayLgMobile.fontSize, 28);
  });

  testWidgets('reduced motion collapses animation durations to zero', (tester) async {
    late bool reduced;
    late Duration enter;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              reduced = AppMotion.reduced(context);
              enter = AppMotion.enter(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    expect(reduced, isTrue);
    expect(enter, Duration.zero);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: false),
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              reduced = AppMotion.reduced(context);
              enter = AppMotion.enter(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    expect(reduced, isFalse);
    expect(enter, const Duration(milliseconds: 220));
  });

  testWidgets('primary button taps, then disables when onPressed is null', (tester) async {
    var taps = 0;
    await _pump(tester, AppPrimaryButton(label: 'Terbitkan', onPressed: () => taps++));

    await tester.tap(find.byType(FilledButton));
    expect(taps, 1);

    await _pump(tester, const AppPrimaryButton(label: 'Terbitkan', onPressed: null));
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    await tester.tap(find.byType(FilledButton));
    expect(taps, 1);
  });

  testWidgets('primary button shows progress and blocks taps while loading', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      AppPrimaryButton(label: 'Terbitkan', loading: true, onPressed: () => taps++),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Terbitkan'), findsNothing);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(taps, 0);
  });

  testWidgets('secondary and pill buttons support taps, selection, disabled', (tester) async {
    var secondaryTaps = 0;
    var pillTaps = 0;
    await _pump(
      tester,
      Column(
        children: [
          AppSecondaryButton(label: 'Muat ulang', onPressed: () => secondaryTaps++),
          AppPillButton(
            label: 'Antrean',
            selected: true,
            badgeCount: 3,
            counterlineIcon: CounterlineIcons.waitingLine,
            onPressed: () => pillTaps++,
          ),
        ],
      ),
    );

    await tester.tap(find.byType(OutlinedButton).first);
    expect(secondaryTaps, 1);
    expect(find.text('3'), findsOneWidget);
    expect(find.byKey(const Key('pill-badge')), findsOneWidget);
    expect(find.byType(CounterlineIcon), findsOneWidget);

    await tester.tap(find.byType(OutlinedButton).last);
    expect(pillTaps, 1);

    await _pump(tester, const AppPillButton(label: 'Antrean', onPressed: null));
    final pill = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    expect(pill.onPressed, isNull);
    await tester.tap(find.byType(OutlinedButton));
    expect(pillTaps, 1);
  });

  testWidgets('text field exposes its error copy and disabled state', (tester) async {
    await _pump(tester, const AppTextField(label: 'Nama usaha', errorText: 'Wajib diisi'));

    expect(find.text('Wajib diisi'), findsOneWidget);
    var field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.errorText, 'Wajib diisi');
    expect(field.enabled, isTrue);

    await _pump(tester, const AppTextField(label: 'Nama usaha', enabled: false));
    field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
  });

  testWidgets('search field keeps one Counterline height and decoration', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      AppSearchField(
        fieldKey: const Key('search-field'),
        controller: controller,
        hintText: 'Cari nama atau topik...',
        semanticLabel: 'Cari pelanggan',
      ),
    );

    expect(find.byKey(const Key('search-field')), findsOneWidget);
    expect(tester.getSize(find.byType(AppSearchField)).height, AppSearchField.height);
    expect(AppSearchField.height, greaterThanOrEqualTo(48));

    final field = tester.widget<TextField>(find.byType(TextField));
    final decoration = field.decoration!;
    final scheme = AppTheme.light().colorScheme;
    expect(decoration.filled, isTrue);
    expect(decoration.fillColor, scheme.surfaceContainerLow);
    final border = decoration.enabledBorder! as OutlineInputBorder;
    expect(border.borderRadius, BorderRadius.circular(AppRadii.md));
    expect((decoration.focusedBorder! as OutlineInputBorder).borderSide.color, scheme.primary);
  });

  testWidgets('status badge renders label, icon, and attention tone', (tester) async {
    await _pump(
      tester,
      const AppStatusBadge(
        label: 'Baru',
        tone: AppStatusTone.attention,
        icon: Icons.fiber_new_outlined,
      ),
    );

    expect(find.text('Baru'), findsOneWidget);
    expect(find.byIcon(Icons.fiber_new_outlined), findsOneWidget);
    final scheme = AppTheme.light().colorScheme;
    final container = tester.widget<Container>(
      find.descendant(of: find.byType(AppStatusBadge), matching: find.byType(Container)),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, scheme.secondaryContainer);
  });

  testWidgets('tonal card and surface apply Counterline tones and hairline', (tester) async {
    await _pump(
      tester,
      const Column(
        children: [
          AppTonalCard(child: Text('Kartu utama')),
          AppSurface(tone: AppSurfaceTone.attention, child: Text('Perlu ditinjau')),
        ],
      ),
    );

    expect(find.text('Kartu utama'), findsOneWidget);
    expect(find.text('Perlu ditinjau'), findsOneWidget);
    final scheme = AppTheme.light().colorScheme;

    final cardContainer = tester.widget<Container>(
      find.descendant(of: find.byType(AppTonalCard), matching: find.byType(Container)).first,
    );
    final cardDecoration = cardContainer.decoration! as BoxDecoration;
    expect(cardDecoration.color, scheme.surfaceContainerLowest);
    expect(
      (cardDecoration.border! as Border).top.color,
      scheme.outlineVariant.withValues(alpha: 0.85),
    );

    final attentionContainer = tester.widget<Container>(
      find.descendant(of: find.byType(AppSurface), matching: find.byType(Container)).last,
    );
    final attentionDecoration = attentionContainer.decoration! as BoxDecoration;
    expect(attentionDecoration.color, scheme.secondaryContainer);
    expect(
      (attentionDecoration.border! as Border).top.color,
      scheme.secondary.withValues(alpha: 0.55),
    );
  });

  testWidgets('verified and unverified badges render their tokens', (tester) async {
    await _pump(
      tester,
      const Column(
        children: [
          AppVerificationBadge(verified: true, label: 'Terverifikasi'),
          AppVerificationBadge(verified: false, label: 'Belum diverifikasi'),
        ],
      ),
    );

    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(find.text('Belum diverifikasi'), findsOneWidget);
    final scheme = AppTheme.light().colorScheme;
    final containers = tester
        .widgetList<Container>(
          find.descendant(of: find.byType(AppVerificationBadge), matching: find.byType(Container)),
        )
        .toList();
    expect((containers[0].decoration! as BoxDecoration).color, CounterlineColors.verified);
    final unverified = containers[1].decoration! as BoxDecoration;
    expect(unverified.color, scheme.surfaceContainerLowest);
    expect((unverified.border! as Border).top.color, scheme.outlineVariant);
  });

  testWidgets('section header uses one muted label style with trailing slot', (tester) async {
    await _pump(tester, const AppSectionHeader(label: 'Shared Location', trailing: Text('0.3 mi')));

    final label = tester.widget<Text>(find.text('Shared Location'));
    expect(
      label.style,
      AppTypography.sectionLabel.copyWith(color: AppTheme.light().colorScheme.onSurfaceVariant),
    );
    expect(find.text('0.3 mi'), findsOneWidget);
  });

  testWidgets('avatar renders initials and optional verified overlay', (tester) async {
    await _pump(
      tester,
      const Row(
        children: [
          AppAvatar(name: 'Rina Sari'),
          AppAvatar(name: 'Budi', verified: true, size: 48),
        ],
      ),
    );

    expect(find.text('RS'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.byType(CounterlineIcon), findsOneWidget);
  });

  testWidgets('Counterline icons render custom 1.75px stroke painters', (tester) async {
    await _pump(
      tester,
      const Row(
        children: [
          CounterlineIcon(CounterlineIcons.activeChat),
          CounterlineIcon(CounterlineIcons.waitingLine, semanticLabel: 'Antrean'),
        ],
      ),
    );

    final icons = tester.widgetList<CounterlineIcon>(find.byType(CounterlineIcon));
    expect(icons, hasLength(2));
    expect(icons.first.strokeWidth, 1.75);
    expect(CounterlineIcon.defaultStrokeWidth, 1.75);
    expect(find.bySemanticsLabel('Antrean'), findsOneWidget);

    final painter = find
        .byType(CustomPaint)
        .evaluate()
        .map((e) {
          final widget = e.widget as CustomPaint;
          return widget.painter;
        })
        .whereType<CounterlineIconPainter>()
        .first;
    expect(painter.strokeWidth, 1.75);
    expect(painter.icon, CounterlineIconName.activeChat);
  });

  testWidgets('empty state renders copy and runs its recovery action', (tester) async {
    var retries = 0;
    await _pump(
      tester,
      AppEmptyState(
        title: 'Tidak ada chat baru',
        message: 'Pekerjaan baru akan muncul di sini.',
        icon: Icons.forum_outlined,
        action: AppSecondaryButton(label: 'Muat ulang', onPressed: () => retries++),
      ),
    );

    expect(find.text('Tidak ada chat baru'), findsOneWidget);
    expect(find.text('Pekerjaan baru akan muncul di sini.'), findsOneWidget);
    expect(find.byIcon(Icons.forum_outlined), findsOneWidget);

    await tester.tap(find.byType(OutlinedButton));
    expect(retries, 1);
  });

  testWidgets('primitives resolve dark-theme surfaces', (tester) async {
    await _pump(tester, const AppTonalCard(child: Text('Mode gelap')), theme: AppTheme.dark());

    final scheme = AppTheme.dark().colorScheme;
    final container = tester.widget<Container>(
      find.descendant(of: find.byType(AppTonalCard), matching: find.byType(Container)).first,
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, scheme.surfaceContainerLowest);
    expect((decoration.border! as Border).top.color, scheme.outlineVariant.withValues(alpha: 0.85));
  });
  testWidgets('view header composes title, count, subtitle, trailing and bottom', (tester) async {
    await _pump(
      tester,
      const AppViewHeader(
        title: 'Calls',
        count: 7,
        countKey: Key('view-count'),
        subtitle: 'Incoming and missed',
        topBar: Text('Top'),
        trailing: Text('Action'),
        bottom: Text('Controls'),
      ),
    );

    expect(find.text('Calls'), findsOneWidget);
    expect(find.byKey(const Key('view-count')), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Incoming and missed'), findsOneWidget);
    expect(find.text('Top'), findsOneWidget);
    expect(find.text('Action'), findsOneWidget);
    expect(find.text('Controls'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Calls'));
    expect(
      title.style,
      AppTypography.headlineMd.copyWith(color: AppTheme.light().colorScheme.onSurface),
    );
  });

  testWidgets('master-detail layout applies consistent list pane widths and divider', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> pumpAtWidth(double width, {Widget? trailing}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SizedBox(
              width: width,
              height: 600,
              child: AppMasterDetailLayout(
                listPane: const SizedBox(key: Key('list-pane')),
                detailPane: const SizedBox(key: Key('detail-pane')),
                trailingPane: trailing,
              ),
            ),
          ),
        ),
      );
    }

    await pumpAtWidth(900);
    expect(tester.getSize(find.byKey(const Key('list-pane'))).width, 350.0);
    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('detail-pane'))).width, 900 - 350 - 1);

    await pumpAtWidth(1200, trailing: const SizedBox(key: Key('trailing-pane'), width: 280));
    expect(tester.getSize(find.byKey(const Key('list-pane'))).width, 380.0);
    expect(tester.getSize(find.byKey(const Key('detail-pane'))).width, 1200 - 380 - 1 - 280);
  });
}
