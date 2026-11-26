import 'package:flutter/material.dart';
import 'package:umkm_app/domain/workshop_models.dart';

class WorkshopColors extends ThemeExtension<WorkshopColors> {
  const WorkshopColors({
    required this.accent,
    required this.onAccent,
    required this.surfaceContainer,
    required this.border,
    required this.controlBorder,
    required this.mutedForeground,
    required this.successBg,
    required this.successFg,
    required this.warningBg,
    required this.warningFg,
    required this.dangerBg,
    required this.dangerFg,
    required this.infoBg,
    required this.infoFg,
    required this.neutralBg,
    required this.neutralFg,
    required this.tealBg,
    required this.tealFg,
  });

  final Color accent;
  final Color onAccent;
  final Color surfaceContainer;
  final Color border;
  final Color controlBorder;
  final Color mutedForeground;
  final Color successBg;
  final Color successFg;
  final Color warningBg;
  final Color warningFg;
  final Color dangerBg;
  final Color dangerFg;
  final Color infoBg;
  final Color infoFg;
  final Color neutralBg;
  final Color neutralFg;
  final Color tealBg;
  final Color tealFg;

  static const light = WorkshopColors(
    accent: Color(0xFFC2410C),
    onAccent: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFE9EEF6),
    border: Color(0xFFBFDBFE),
    controlBorder: Color(0xFF64748B),
    mutedForeground: Color(0xFF475569),
    successBg: Color(0xFFD1FAE5),
    successFg: Color(0xFF047857),
    warningBg: Color(0xFFFEF3C7),
    warningFg: Color(0xFF92400E),
    dangerBg: Color(0xFFFEE2E2),
    dangerFg: Color(0xFFB91C1C),
    infoBg: Color(0xFFDBEAFE),
    infoFg: Color(0xFF1D4ED8),
    neutralBg: Color(0xFFE2E8F0),
    neutralFg: Color(0xFF475569),
    tealBg: Color(0xFFCCFBF1),
    tealFg: Color(0xFF0F766E),
  );

  static const dark = WorkshopColors(
    accent: Color(0xFFFB923C),
    onAccent: Color(0xFF1C0A00),
    surfaceContainer: Color(0xFF111C30),
    border: Color(0xFF283A5A),
    controlBorder: Color(0xFF7C92B0),
    mutedForeground: Color(0xFF94A3B8),
    successBg: Color(0xFF064E3B),
    successFg: Color(0xFF6EE7B7),
    warningBg: Color(0xFF451A03),
    warningFg: Color(0xFFFCD34D),
    dangerBg: Color(0xFF450A0A),
    dangerFg: Color(0xFFFCA5A5),
    infoBg: Color(0xFF172554),
    infoFg: Color(0xFF93C5FD),
    neutralBg: Color(0xFF1E293B),
    neutralFg: Color(0xFFCBD5E1),
    tealBg: Color(0xFF134E4A),
    tealFg: Color(0xFF5EEAD4),
  );

  (Color bg, Color fg) statusColors(OrderStatus status) {
    return switch (status) {
      OrderStatus.antri => (neutralBg, neutralFg),
      OrderStatus.dikerjakan => (infoBg, infoFg),
      OrderStatus.menungguPart => (warningBg, warningFg),
      OrderStatus.selesai => (successBg, successFg),
      OrderStatus.diambil => (tealBg, tealFg),
      OrderStatus.dibatalkan => (dangerBg, dangerFg),
    };
  }

  @override
  WorkshopColors copyWith({
    Color? accent,
    Color? onAccent,
    Color? surfaceContainer,
    Color? border,
    Color? controlBorder,
    Color? mutedForeground,
    Color? successBg,
    Color? successFg,
    Color? warningBg,
    Color? warningFg,
    Color? dangerBg,
    Color? dangerFg,
    Color? infoBg,
    Color? infoFg,
    Color? neutralBg,
    Color? neutralFg,
    Color? tealBg,
    Color? tealFg,
  }) => WorkshopColors(
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    surfaceContainer: surfaceContainer ?? this.surfaceContainer,
    border: border ?? this.border,
    controlBorder: controlBorder ?? this.controlBorder,
    mutedForeground: mutedForeground ?? this.mutedForeground,
    successBg: successBg ?? this.successBg,
    successFg: successFg ?? this.successFg,
    warningBg: warningBg ?? this.warningBg,
    warningFg: warningFg ?? this.warningFg,
    dangerBg: dangerBg ?? this.dangerBg,
    dangerFg: dangerFg ?? this.dangerFg,
    infoBg: infoBg ?? this.infoBg,
    infoFg: infoFg ?? this.infoFg,
    neutralBg: neutralBg ?? this.neutralBg,
    neutralFg: neutralFg ?? this.neutralFg,
    tealBg: tealBg ?? this.tealBg,
    tealFg: tealFg ?? this.tealFg,
  );

  @override
  WorkshopColors lerp(WorkshopColors? other, double t) {
    if (other is! WorkshopColors) return this;
    return WorkshopColors(
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      surfaceContainer:
          Color.lerp(surfaceContainer, other.surfaceContainer, t) ??
          surfaceContainer,
      border: Color.lerp(border, other.border, t) ?? border,
      controlBorder:
          Color.lerp(controlBorder, other.controlBorder, t) ?? controlBorder,
      mutedForeground:
          Color.lerp(mutedForeground, other.mutedForeground, t) ??
          mutedForeground,
      successBg: Color.lerp(successBg, other.successBg, t) ?? successBg,
      successFg: Color.lerp(successFg, other.successFg, t) ?? successFg,
      warningBg: Color.lerp(warningBg, other.warningBg, t) ?? warningBg,
      warningFg: Color.lerp(warningFg, other.warningFg, t) ?? warningFg,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t) ?? dangerBg,
      dangerFg: Color.lerp(dangerFg, other.dangerFg, t) ?? dangerFg,
      infoBg: Color.lerp(infoBg, other.infoBg, t) ?? infoBg,
      infoFg: Color.lerp(infoFg, other.infoFg, t) ?? infoFg,
      neutralBg: Color.lerp(neutralBg, other.neutralBg, t) ?? neutralBg,
      neutralFg: Color.lerp(neutralFg, other.neutralFg, t) ?? neutralFg,
      tealBg: Color.lerp(tealBg, other.tealBg, t) ?? tealBg,
      tealFg: Color.lerp(tealFg, other.tealFg, t) ?? tealFg,
    );
  }
}

class WorkshopTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final tokens = isDark ? WorkshopColors.dark : WorkshopColors.light;

    final colorScheme = isDark
        ? const ColorScheme.dark(
            primary: Color(0xFF60A5FA),
            onPrimary: Color(0xFF08142B),
            secondary: Color(0xFF3B82F6),
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFF1E3A8A),
            onSecondaryContainer: Color(0xFFDBEAFE),
            surface: Color(0xFF17253D),
            onSurface: Color(0xFFF1F5F9),
            onSurfaceVariant: Color(0xFFCBD5E1),
            error: Color(0xFFF87171),
            onError: Color(0xFF2D0505),
            outline: Color(0xFF7C92B0),
          )
        : const ColorScheme.light(
            primary: Color(0xFF1E40AF),
            onPrimary: Color(0xFFFFFFFF),
            secondary: Color(0xFF3B82F6),
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFFDBEAFE),
            onSecondaryContainer: Color(0xFF1E3A8A),
            surface: Color(0xFFFFFFFF),
            onSurface: Color(0xFF0F172A),
            onSurfaceVariant: Color(0xFF475569),
            error: Color(0xFFDC2626),
            onError: Color(0xFFFFFFFF),
            outline: Color(0xFF64748B),
          );

    final scaffoldBg = isDark
        ? const Color(0xFF0B1220)
        : const Color(0xFFEFF6FF);
    final navIndicator = isDark
        ? const Color(0xFF1E3A8A)
        : const Color(0xFFBFDBFE);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: isDark
            ? const Color(0xFF111C30)
            : const Color(0xFF1E40AF),
        foregroundColor: isDark ? const Color(0xFFF1F5F9) : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: tokens.border, width: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF0B1220) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: tokens.controlBorder, width: 1.3),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: tokens.controlBorder, width: 1.3),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(color: tokens.controlBorder, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surface,
        selectedColor: colorScheme.secondaryContainer,
        checkmarkColor: colorScheme.onSecondaryContainer,
        side: BorderSide(color: tokens.controlBorder, width: 1.2),
        labelStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.accent,
        foregroundColor: tokens.onAccent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surfaceContainer,
        indicatorColor: navIndicator,
        elevation: 0,
        height: 80,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.onSecondaryContainer
                : tokens.mutedForeground,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.onSecondaryContainer
                : tokens.mutedForeground,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.surfaceContainer,
        indicatorColor: navIndicator,
        selectedIconTheme: IconThemeData(
          color: colorScheme.onSecondaryContainer,
        ),
        unselectedIconTheme: IconThemeData(color: tokens.mutedForeground),
        selectedLabelTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSecondaryContainer,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontWeight: FontWeight.w500,
          color: tokens.mutedForeground,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

extension WorkshopThemeContext on BuildContext {
  WorkshopColors get wsColors =>
      Theme.of(this).extension<WorkshopColors>() ?? WorkshopColors.light;

  TextStyle tabularText(TextStyle? base, {bool monospace = false}) {
    return (base ?? const TextStyle()).copyWith(
      fontFamily: monospace ? 'monospace' : base?.fontFamily,
      fontFamilyFallback: monospace ? const ['Consolas', 'Roboto Mono'] : null,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
