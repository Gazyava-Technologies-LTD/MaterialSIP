import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import '../core/desktop/windows_desktop_service.dart';
import '../features/shell/app_shell.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';

class MaterialSipApp extends StatelessWidget {
  const MaterialSipApp({
    super.key,
    required this.controller,
    this.desktopService,
  });

  final AppController controller;
  final WindowsDesktopService? desktopService;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final seed = controller.effectiveSeedColor;

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          themeMode: settings.themeMode,
          theme: MaterialSipTheme.build(
            brightness: Brightness.light,
            seedColor: seed,
            variant: settings.colorVariant,
          ),
          darkTheme: MaterialSipTheme.build(
            brightness: Brightness.dark,
            seedColor: seed,
            variant: settings.colorVariant,
          ),
          home: controller.isReady
              ? _DesktopSyncedShell(
                  controller: controller,
                  desktopService: desktopService,
                )
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
        );
      },
    );
  }
}

class _DesktopSyncedShell extends StatefulWidget {
  const _DesktopSyncedShell({
    required this.controller,
    required this.desktopService,
  });

  final AppController controller;
  final WindowsDesktopService? desktopService;

  @override
  State<_DesktopSyncedShell> createState() => _DesktopSyncedShellState();
}

class _DesktopSyncedShellState extends State<_DesktopSyncedShell> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDesktop();
  }

  @override
  void didUpdateWidget(covariant _DesktopSyncedShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncDesktop();
  }

  void _syncDesktop() {
    final service = widget.desktopService;
    if (service == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        service.syncLocalizationAndTheme(l10n, theme);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      controller: widget.controller,
      externalIncomingPopupActive:
          widget.desktopService?.isNativePopupActive ?? false,
    );
  }
}
