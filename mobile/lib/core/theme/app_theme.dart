import 'package:material_ui/material_ui.dart';

class AppTheme {
  const AppTheme._();

  static const brandGreen = Color(0xFF287A63);

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: brandGreen,
          brightness: Brightness.light,
          surface: const Color(0xFFF5F8F5),
        ).copyWith(
          primary: const Color(0xFF246E5A),
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFD8EEE4),
          onPrimaryContainer: const Color(0xFF103D31),
          secondary: const Color(0xFF4F7968),
          surface: const Color(0xFFF5F8F5),
          onSurface: const Color(0xFF17231E),
          onSurfaceVariant: const Color(0xFF4E5D55),
          outline: const Color(0xFF718078),
          outlineVariant: const Color(0xFFD4DED7),
          error: const Color(0xFFB3261E),
          onError: Colors.white,
          errorContainer: const Color(0xFFF9DEDC),
          onErrorContainer: const Color(0xFF410E0B),
        );

    return _build(scheme, Brightness.light);
  }

  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: brandGreen,
          brightness: Brightness.dark,
          surface: const Color(0xFF17211E),
        ).copyWith(
          primary: const Color(0xFF83D3B4),
          onPrimary: const Color(0xFF073B2D),
          primaryContainer: const Color(0xFF214B3D),
          onPrimaryContainer: const Color(0xFFD1F3E4),
          secondary: const Color(0xFFA8CDBA),
          surface: const Color(0xFF17211E),
          onSurface: const Color(0xFFE7F0EA),
          onSurfaceVariant: const Color(0xFFC0CDC4),
          outline: const Color(0xFF87968D),
          outlineVariant: const Color(0xFF46564D),
          error: const Color(0xFFFFB4AB),
          onError: const Color(0xFF690005),
          errorContainer: const Color(0xFF5C1714),
          onErrorContainer: const Color(0xFFFFDAD6),
        );

    return _build(scheme, Brightness.dark);
  }

  static ThemeData _build(ColorScheme scheme, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final textTheme = (dark ? ThemeData.dark() : ThemeData.light()).textTheme
        .apply(
          fontFamily: 'Arial',
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: 'Arial',
      visualDensity: VisualDensity.standard,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: dark ? 1 : 0,
        margin: EdgeInsets.zero,
        color: dark ? const Color(0xFF202C27) : Colors.white,
        shadowColor: const Color(0x1F17231E),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: dark ? const Color(0xFF34443C) : const Color(0xFFE1E9E3),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF1D2924) : Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 16,
        ),
        prefixIconColor: scheme.primary,
        suffixIconColor: scheme.onSurfaceVariant,
        floatingLabelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: scheme.primary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 72,
        backgroundColor: dark ? const Color(0xFF17211E) : Colors.white,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: dark ? const Color(0xFF17211E) : Colors.white,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: TextStyle(
          color: scheme.primary,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: BorderSide(color: scheme.outlineVariant),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 1,
        color: scheme.outlineVariant,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.all(16),
      ),
      dialogTheme: DialogThemeData(
        elevation: 2,
        backgroundColor: dark ? const Color(0xFF202C27) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}

class AppHealthColors {
  const AppHealthColors._();

  static Color normal(BuildContext context) =>
      Theme.of(context).colorScheme.primary;

  static Color high(BuildContext context) =>
      highFor(Theme.of(context).brightness);

  static Color low(BuildContext context) =>
      lowFor(Theme.of(context).brightness);

  static Color highFor(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFFFFC078)
      : const Color(0xFF8A4B08);

  static Color lowFor(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFFFFB4AB)
      : const Color(0xFFB3261E);
}
