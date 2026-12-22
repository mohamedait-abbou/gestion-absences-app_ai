import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Identité visuelle de l'application : indigo académique + accents teal/ambre.
class AppTheme {
  const AppTheme._();

  static const Color _graine = Color(0xFF4F46E5);
  static const Color _secondaire = Color(0xFF0D9488);

  static ThemeData clair() => _construire(Brightness.light);
  static ThemeData sombre() => _construire(Brightness.dark);

  static ThemeData _construire(Brightness luminosite) {
    final sombre = luminosite == Brightness.dark;

    final schema =
        ColorScheme.fromSeed(
          seedColor: _graine,
          brightness: luminosite,
        ).copyWith(
          primary: sombre ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5),
          onPrimary: sombre ? const Color(0xFF1E1B4B) : Colors.white,
          primaryContainer: sombre
              ? const Color(0xFF3730A3)
              : const Color(0xFFE0E7FF),
          onPrimaryContainer: sombre
              ? const Color(0xFFE0E7FF)
              : const Color(0xFF312E81),
          secondary: sombre ? const Color(0xFF5EEAD4) : _secondaire,
          onSecondary: sombre ? const Color(0xFF042F2E) : Colors.white,
          secondaryContainer: sombre
              ? const Color(0xFF115E59)
              : const Color(0xFFCCFBF1),
          onSecondaryContainer: sombre
              ? const Color(0xFFCCFBF1)
              : const Color(0xFF134E4A),
          tertiary: sombre ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
          onTertiary: sombre ? const Color(0xFF451A03) : Colors.white,
          tertiaryContainer: sombre
              ? const Color(0xFF78350F)
              : const Color(0xFFFEF3C7),
          onTertiaryContainer: sombre
              ? const Color(0xFFFEF3C7)
              : const Color(0xFF78350F),
          surface: sombre ? const Color(0xFF171B2C) : Colors.white,
          onSurface: sombre ? const Color(0xFFE8EAF3) : const Color(0xFF171A2B),
          onSurfaceVariant: sombre
              ? const Color(0xFFA7AEC4)
              : const Color(0xFF5A6378),
          surfaceContainerLowest: sombre
              ? const Color(0xFF0C0F1B)
              : Colors.white,
          surfaceContainerLow: sombre
              ? const Color(0xFF141827)
              : const Color(0xFFF8F9FD),
          surfaceContainer: sombre
              ? const Color(0xFF1B2032)
              : const Color(0xFFF2F4FA),
          surfaceContainerHigh: sombre
              ? const Color(0xFF232940)
              : const Color(0xFFEAEEF7),
          surfaceContainerHighest: sombre
              ? const Color(0xFF2B324D)
              : const Color(0xFFE2E7F3),
          outline: sombre ? const Color(0xFF6B7592) : const Color(0xFF8A93A8),
          outlineVariant: sombre
              ? const Color(0xFF343B55)
              : const Color(0xFFDCE1EE),
          error: sombre ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626),
          onError: sombre ? const Color(0xFF450A0A) : Colors.white,
          errorContainer: sombre
              ? const Color(0xFF7F1D1D)
              : const Color(0xFFFEE2E2),
          onErrorContainer: sombre
              ? const Color(0xFFFEE2E2)
              : const Color(0xFF7F1D1D),
        );

    final base = ThemeData(colorScheme: schema, useMaterial3: true);
    final t = base.textTheme;
    final texte = t.copyWith(
      headlineMedium: t.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineSmall: t.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleLarge: t.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: t.bodyLarge?.copyWith(height: 1.4),
      bodyMedium: t.bodyMedium?.copyWith(height: 1.35),
      bodySmall: t.bodySmall?.copyWith(height: 1.35),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      labelMedium: t.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      labelSmall: t.labelSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );

    final contour = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: schema.outlineVariant),
    );

    final boutonArrondi = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );

    return base.copyWith(
      scaffoldBackgroundColor: sombre
          ? const Color(0xFF0E1220)
          : const Color(0xFFF4F6FB),
      textTheme: texte,
      appBarTheme: AppBarThemeData(
        backgroundColor: sombre ? const Color(0xFF0E1220) : Colors.white,
        foregroundColor: schema.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.8,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: schema.onSurface,
        ),
        iconTheme: IconThemeData(color: schema.onSurface),
        actionsIconTheme: IconThemeData(color: schema.onSurfaceVariant),
        systemOverlayStyle: sombre
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: schema.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: schema.outlineVariant.withValues(alpha: sombre ? 0.8 : 0.7),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: sombre ? schema.surfaceContainerLow : schema.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        labelStyle: TextStyle(color: schema.onSurfaceVariant),
        floatingLabelStyle: TextStyle(
          color: schema.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          color: schema.onSurfaceVariant.withValues(alpha: 0.7),
        ),
        prefixIconColor: schema.onSurfaceVariant,
        suffixIconColor: schema.onSurfaceVariant,
        border: contour,
        enabledBorder: contour,
        disabledBorder: contour.copyWith(
          borderSide: BorderSide(
            color: schema.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: contour.copyWith(
          borderSide: BorderSide(color: schema.primary, width: 1.8),
        ),
        errorBorder: contour.copyWith(
          borderSide: BorderSide(color: schema.error),
        ),
        focusedErrorBorder: contour.copyWith(
          borderSide: BorderSide(color: schema.error, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: boutonArrondi,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: boutonArrondi,
          foregroundColor: schema.onSurface,
          side: BorderSide(color: schema.outlineVariant.withValues(alpha: 0.9)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: schema.primary,
        foregroundColor: schema.onPrimary,
        elevation: 2,
        highlightElevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        extendedTextStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: sombre ? const Color(0xFF141827) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: schema.primaryContainer.withValues(
          alpha: sombre ? 0.9 : 1,
        ),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selectionne = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selectionne ? FontWeight.w700 : FontWeight.w500,
            color: selectionne ? schema.primary : schema.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selectionne = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selectionne ? schema.primary : schema.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: sombre
            ? schema.surfaceContainerHigh
            : const Color(0xFFEEF1F8),
        selectedColor: schema.primaryContainer,
        side: BorderSide(color: Colors.transparent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: schema.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: schema.onPrimaryContainer,
        ),
        iconTheme: IconThemeData(size: 16, color: schema.onSurfaceVariant),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: schema.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: schema.onSurface,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: schema.onSurfaceVariant,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: sombre
            ? schema.surfaceContainerHighest
            : const Color(0xFF1F2437),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: const Color(0xFF93C5FD),
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: schema.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: TextStyle(fontSize: 14, color: schema.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: schema.surface,
        modalBackgroundColor: schema.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        modalElevation: 4,
        showDragHandle: true,
        dragHandleColor: schema.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: schema.onSurfaceVariant,
        textColor: schema.onSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        minVerticalPadding: 10,
        horizontalTitleGap: 12,
        titleTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: schema.onSurface,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 13,
          height: 1.3,
          color: schema.onSurfaceVariant,
        ),
        leadingAndTrailingTextStyle: TextStyle(
          fontSize: 12,
          color: schema.onSurfaceVariant,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: schema.outlineVariant.withValues(alpha: 0.7),
        thickness: 1,
        space: 16,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: BorderSide(color: schema.outline, width: 1.6),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: schema.primary,
        linearTrackColor: schema.surfaceContainerHighest,
        circularTrackColor: schema.surfaceContainerHighest,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: sombre ? schema.surfaceContainerHighest : const Color(0xFF1F2437),
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}
