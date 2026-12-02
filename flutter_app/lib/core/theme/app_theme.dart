import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Central theme configuration for Smart Riyal.
///
/// Uses system fonts (San Francisco on iOS, Roboto on Android) so no custom
/// font assets are needed.  All sizes follow Material 3 typescale conventions.
class AppTheme {
  AppTheme._();

  // -------------------------------------------------------------------------
  // Colour schemes
  // -------------------------------------------------------------------------
  static final ColorScheme _darkScheme = ColorScheme.dark(
    primary: kBrand,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFF5A0F25),
    onPrimaryContainer: const Color(0xFFFFD9E2),
    secondary: kAccentPink,
    onSecondary: const Color(0xFF3A0020),
    secondaryContainer: const Color(0xFF5C1235),
    onSecondaryContainer: kAccentPink,
    tertiary: kAccentGold,
    onTertiary: const Color(0xFF3B2500),
    error: const Color(0xFFFFB4AB),
    onError: const Color(0xFF690005),
    surface: kCardDark,
    onSurface: const Color(0xFFF0E0E4),
    surfaceContainerHighest: const Color(0xFF2A1A1F),
    outline: const Color(0xFF5A3D44),
    outlineVariant: const Color(0xFF3A2028),
  );

  static final ColorScheme _lightScheme = ColorScheme.light(
    primary: kBrand,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFFFD9E2),
    onPrimaryContainer: const Color(0xFF3B0015),
    secondary: const Color(0xFF7D3352),
    onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFFFD9E5),
    onSecondaryContainer: const Color(0xFF320B25),
    tertiary: const Color(0xFF7B5800),
    onTertiary: Colors.white,
    error: const Color(0xFFBA1A1A),
    onError: Colors.white,
    surface: kBgLight,
    onSurface: const Color(0xFF1F1215),
    surfaceContainerHighest: const Color(0xFFEDD8DC),
    outline: const Color(0xFF9F7E85),
    outlineVariant: const Color(0xFFD6BBBF),
  );

  // -------------------------------------------------------------------------
  // Text themes (system font)
  // -------------------------------------------------------------------------
  static TextTheme _buildTextTheme(ColorScheme scheme) {
    final base = scheme.brightness == Brightness.dark
        ? Typography.whiteMountainView
        : Typography.blackMountainView;
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        fontSize: 57,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
      ),
      displayMedium: base.displayMedium?.copyWith(
        fontSize: 45,
        fontWeight: FontWeight.w700,
      ),
      displaySmall: base.displaySmall?.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w600,
      ),
      headlineLarge: base.headlineLarge?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Input decoration theme
  // -------------------------------------------------------------------------
  static InputDecorationTheme _inputDecorationTheme(ColorScheme scheme) {
    return InputDecorationTheme(
      filled: true,
      fillColor: scheme.brightness == Brightness.dark
          ? const Color(0xFF2A1A1F)
          : const Color(0xFFF0E0E4),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusButton),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusButton),
        borderSide: BorderSide(
          color: scheme.outlineVariant,
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusButton),
        borderSide: BorderSide(
          color: scheme.primary,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusButton),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusButton),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      labelStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6)),
      hintStyle: TextStyle(color: scheme.onSurface.withValues(alpha: 0.4)),
      prefixIconColor: scheme.onSurface.withValues(alpha: 0.5),
      suffixIconColor: scheme.onSurface.withValues(alpha: 0.5),
    );
  }

  // -------------------------------------------------------------------------
  // ElevatedButton theme (brand gradient via wrapper — see BrandButton widget)
  // -------------------------------------------------------------------------
  static ElevatedButtonThemeData _elevatedButtonTheme(ColorScheme scheme) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusButton),
        ),
        elevation: 0,
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // OutlinedButton theme
  // -------------------------------------------------------------------------
  static OutlinedButtonThemeData _outlinedButtonTheme(ColorScheme scheme) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusButton),
        ),
        side: BorderSide(color: scheme.primary, width: 1.5),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // TextButton theme
  // -------------------------------------------------------------------------
  static TextButtonThemeData _textButtonTheme(ColorScheme scheme) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Card theme
  // -------------------------------------------------------------------------
  static CardThemeData _cardTheme(ColorScheme scheme) {
    return CardThemeData(
      elevation: 0,
      color: scheme.brightness == Brightness.dark
          ? kCardDark
          : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusCard),
      ),
      margin: EdgeInsets.zero,
    );
  }

  // -------------------------------------------------------------------------
  // AppBar theme
  // -------------------------------------------------------------------------
  static AppBarTheme _appBarTheme(ColorScheme scheme) {
    return AppBarTheme(
      backgroundColor: scheme.brightness == Brightness.dark
          ? kBgDark
          : kBgLight,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  // -------------------------------------------------------------------------
  // BottomNavigationBar theme
  // -------------------------------------------------------------------------
  static BottomNavigationBarThemeData _bottomNavTheme(ColorScheme scheme) {
    return BottomNavigationBarThemeData(
      backgroundColor: scheme.brightness == Brightness.dark
          ? kCardDark
          : Colors.white,
      selectedItemColor: scheme.primary,
      unselectedItemColor: scheme.onSurface.withValues(alpha: 0.45),
      type: BottomNavigationBarType.fixed,
      elevation: 8,
      selectedLabelStyle:
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      unselectedLabelStyle:
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
    );
  }

  // -------------------------------------------------------------------------
  // Public theme builders
  // -------------------------------------------------------------------------
  static ThemeData get dark {
    final scheme = _darkScheme;
    final text = _buildTextTheme(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: kBgDark,
      textTheme: text,
      inputDecorationTheme: _inputDecorationTheme(scheme),
      elevatedButtonTheme: _elevatedButtonTheme(scheme),
      outlinedButtonTheme: _outlinedButtonTheme(scheme),
      textButtonTheme: _textButtonTheme(scheme),
      cardTheme: _cardTheme(scheme),
      appBarTheme: _appBarTheme(scheme),
      bottomNavigationBarTheme: _bottomNavTheme(scheme),
      dividerColor: scheme.outlineVariant,
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF2A1A1F),
        selectedColor: kBrand,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  static ThemeData get light {
    final scheme = _lightScheme;
    final text = _buildTextTheme(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: kBgLight,
      textTheme: text,
      inputDecorationTheme: _inputDecorationTheme(scheme),
      elevatedButtonTheme: _elevatedButtonTheme(scheme),
      outlinedButtonTheme: _outlinedButtonTheme(scheme),
      textButtonTheme: _textButtonTheme(scheme),
      cardTheme: _cardTheme(scheme),
      appBarTheme: _appBarTheme(scheme),
      bottomNavigationBarTheme: _bottomNavTheme(scheme),
      dividerColor: scheme.outlineVariant,
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFFFD9E2),
        selectedColor: kBrand,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reusable gradient button widget
// ---------------------------------------------------------------------------

/// A full-width button that renders a brand gradient background.
/// Wrap this around anywhere [ElevatedButton] alone isn't enough.
class BrandGradientButton extends StatelessWidget {
  const BrandGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: onPressed == null
            ? const LinearGradient(
                colors: [Color(0xFF5A3D44), Color(0xFF3A2028)],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFC42454), kBrand],
              ),
        borderRadius: BorderRadius.circular(kRadiusButton),
        boxShadow: onPressed == null
            ? []
            : [
                BoxShadow(
                  color: kBrand.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusButton),
          ),
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[icon!, const SizedBox(width: 8)],
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
