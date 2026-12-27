import 'package:material_ui/material_ui.dart';

/// Semantic Material 3 Expressive tokens for telephony states, shapes, and motion.
@immutable
class MaterialSipTokens extends ThemeExtension<MaterialSipTokens> {
  const MaterialSipTokens({
    required this.callAccept,
    required this.onCallAccept,
    required this.callAcceptContainer,
    required this.onCallAcceptContainer,
    required this.statusOnline,
    required this.statusOnlineContainer,
    required this.onStatusOnlineContainer,
    required this.statusWarning,
    required this.statusWarningContainer,
    required this.onStatusWarningContainer,
    required this.recording,
    required this.recordingContainer,
    required this.onRecordingContainer,
    this.radiusSm = 12,
    this.radiusMd = 16,
    this.radiusLg = 24,
    this.radiusXl = 32,
    this.dialKeyRestRadius = 26,
    this.dialKeyPressedRadius = 14,
    this.controlActiveRadius = 16,
    this.expressiveFast = const Duration(milliseconds: 160),
    this.expressiveMedium = const Duration(milliseconds: 300),
    this.expressiveSpatialCurve = Curves.easeOutBack,
    this.expressiveStandardCurve = Curves.easeOutCubic,
  });

  final Color callAccept;
  final Color onCallAccept;
  final Color callAcceptContainer;
  final Color onCallAcceptContainer;

  final Color statusOnline;
  final Color statusOnlineContainer;
  final Color onStatusOnlineContainer;

  final Color statusWarning;
  final Color statusWarningContainer;
  final Color onStatusWarningContainer;

  final Color recording;
  final Color recordingContainer;
  final Color onRecordingContainer;

  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double radiusXl;
  final double dialKeyRestRadius;
  final double dialKeyPressedRadius;
  final double controlActiveRadius;

  final Duration expressiveFast;
  final Duration expressiveMedium;
  final Curve expressiveSpatialCurve;
  final Curve expressiveStandardCurve;

  factory MaterialSipTokens.fromBrightness(
    Brightness brightness,
    ColorScheme scheme,
  ) {
    final isDark = brightness == Brightness.dark;
    // Harmonize semantic telephony hues gently toward the active Material You seed.
    final greenBase = Color.lerp(
      isDark ? const Color(0xFF6DD58C) : const Color(0xFF146C2E),
      scheme.primary,
      0.08,
    )!;
    final amberBase = Color.lerp(
      isDark ? const Color(0xFFFFCA62) : const Color(0xFF8C5A00),
      scheme.primary,
      0.08,
    )!;

    if (isDark) {
      return MaterialSipTokens(
        callAccept: greenBase,
        onCallAccept: const Color(0xFF003915),
        callAcceptContainer: const Color(0xFF0F5223),
        onCallAcceptContainer: const Color(0xFFC4EED0),
        statusOnline: greenBase,
        statusOnlineContainer: const Color(0xFF134824),
        onStatusOnlineContainer: const Color(0xFFC4EED0),
        statusWarning: amberBase,
        statusWarningContainer: const Color(0xFF553A00),
        onStatusWarningContainer: const Color(0xFFFFDF9E),
        recording: scheme.error,
        recordingContainer: scheme.errorContainer,
        onRecordingContainer: scheme.onErrorContainer,
      );
    }

    return MaterialSipTokens(
      callAccept: greenBase,
      onCallAccept: const Color(0xFFFFFFFF),
      callAcceptContainer: const Color(0xFFC4EED0),
      onCallAcceptContainer: const Color(0xFF072711),
      statusOnline: greenBase,
      statusOnlineContainer: const Color(0xFFD5F5DF),
      onStatusOnlineContainer: const Color(0xFF0A3818),
      statusWarning: amberBase,
      statusWarningContainer: const Color(0xFFFFE7B8),
      onStatusWarningContainer: const Color(0xFF3E2600),
      recording: scheme.error,
      recordingContainer: scheme.errorContainer,
      onRecordingContainer: scheme.onErrorContainer,
    );
  }

  @override
  MaterialSipTokens copyWith({
    Color? callAccept,
    Color? onCallAccept,
    Color? callAcceptContainer,
    Color? onCallAcceptContainer,
    Color? statusOnline,
    Color? statusOnlineContainer,
    Color? onStatusOnlineContainer,
    Color? statusWarning,
    Color? statusWarningContainer,
    Color? onStatusWarningContainer,
    Color? recording,
    Color? recordingContainer,
    Color? onRecordingContainer,
  }) {
    return MaterialSipTokens(
      callAccept: callAccept ?? this.callAccept,
      onCallAccept: onCallAccept ?? this.onCallAccept,
      callAcceptContainer: callAcceptContainer ?? this.callAcceptContainer,
      onCallAcceptContainer:
          onCallAcceptContainer ?? this.onCallAcceptContainer,
      statusOnline: statusOnline ?? this.statusOnline,
      statusOnlineContainer:
          statusOnlineContainer ?? this.statusOnlineContainer,
      onStatusOnlineContainer:
          onStatusOnlineContainer ?? this.onStatusOnlineContainer,
      statusWarning: statusWarning ?? this.statusWarning,
      statusWarningContainer:
          statusWarningContainer ?? this.statusWarningContainer,
      onStatusWarningContainer:
          onStatusWarningContainer ?? this.onStatusWarningContainer,
      recording: recording ?? this.recording,
      recordingContainer: recordingContainer ?? this.recordingContainer,
      onRecordingContainer: onRecordingContainer ?? this.onRecordingContainer,
    );
  }

  @override
  MaterialSipTokens lerp(ThemeExtension<MaterialSipTokens>? other, double t) {
    if (other is! MaterialSipTokens) {
      return this;
    }
    return MaterialSipTokens(
      callAccept: Color.lerp(callAccept, other.callAccept, t)!,
      onCallAccept: Color.lerp(onCallAccept, other.onCallAccept, t)!,
      callAcceptContainer:
          Color.lerp(callAcceptContainer, other.callAcceptContainer, t)!,
      onCallAcceptContainer:
          Color.lerp(onCallAcceptContainer, other.onCallAcceptContainer, t)!,
      statusOnline: Color.lerp(statusOnline, other.statusOnline, t)!,
      statusOnlineContainer:
          Color.lerp(statusOnlineContainer, other.statusOnlineContainer, t)!,
      onStatusOnlineContainer: Color.lerp(
        onStatusOnlineContainer,
        other.onStatusOnlineContainer,
        t,
      )!,
      statusWarning: Color.lerp(statusWarning, other.statusWarning, t)!,
      statusWarningContainer:
          Color.lerp(statusWarningContainer, other.statusWarningContainer, t)!,
      onStatusWarningContainer: Color.lerp(
        onStatusWarningContainer,
        other.onStatusWarningContainer,
        t,
      )!,
      recording: Color.lerp(recording, other.recording, t)!,
      recordingContainer:
          Color.lerp(recordingContainer, other.recordingContainer, t)!,
      onRecordingContainer:
          Color.lerp(onRecordingContainer, other.onRecordingContainer, t)!,
    );
  }
}

/// Curated Material You seed presets alongside dynamic Windows accent color.
class MaterialSipSeeds {
  static const List<Color> presets = [
    Color(0xFF1A73E8), // Cobalt
    Color(0xFF006A6A), // Deep Teal
    Color(0xFF6750A4), // Iris
    Color(0xFFC2410C), // Terracotta
    Color(0xFF1E7E34), // Forest
    Color(0xFFAD1457), // Berry
  ];
}

class MaterialSipTheme {
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static ThemeData build({
    required Brightness brightness,
    required Color seedColor,
    required DynamicSchemeVariant variant,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
      dynamicSchemeVariant: variant,
    );
    final tokens = MaterialSipTokens.fromBrightness(brightness, scheme);

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Segoe UI Variable',
      fontFamilyFallback: const ['Segoe UI', 'Roboto', 'sans-serif'],
      visualDensity: VisualDensity.standard,
      extensions: [tokens],
    );

    final textTheme = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.12,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(tokens.radiusLg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.secondaryContainer,
        height: 72,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.secondaryContainer,
        selectedIconTheme: IconThemeData(
          color: scheme.onSecondaryContainer,
          size: 24,
        ),
        unselectedIconTheme: IconThemeData(
          color: scheme.onSurfaceVariant,
          size: 24,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w500,
          color: scheme.onSurfaceVariant,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: const StadiumBorder(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          borderSide: BorderSide(color: scheme.error),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        selectedColor: scheme.secondaryContainer,
        labelStyle: textTheme.labelLarge,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        elevation: 2,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(tokens.radiusXl),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 44),
          selectedBackgroundColor: scheme.secondaryContainer,
          selectedForegroundColor: scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

extension MaterialSipThemeContext on BuildContext {
  MaterialSipTokens get sipTokens =>
      Theme.of(this).extension<MaterialSipTokens>()!;

  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  TextTheme get textTheme => Theme.of(this).textTheme;
}
