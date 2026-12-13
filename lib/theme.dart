import 'constants.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors extends ThemeExtension<AppColors> {
  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color bubbleReceived;
  final Color bubbleSent;
  final Color selectedTile;
  final Color online;

  const AppColors({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.bubbleReceived,
    required this.bubbleSent,
    required this.selectedTile,
    required this.online,
  });

  static const light = AppColors(
    canvas: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F5FD),
    border: Color(0xFFE2E8F0),
    textPrimary: Color(0xFF0F172A),
    textMuted: Color(0xFF475569),
    bubbleReceived: Color(0xFFF1F5FD),
    bubbleSent: Color(0xFF2563EB),
    selectedTile: Color(0xFFEFF6FF),
    online: Color(0xFF059669),
  );

  static const dark = AppColors(
    canvas: Color(0xFF0B1120),
    surface: Color(0xFF111827),
    surfaceMuted: Color(0xFF1E293B),
    border: Color(0xFF1F2937),
    textPrimary: Color(0xFFF8FAFC),
    textMuted: Color(0xFF94A3B8),
    bubbleReceived: Color(0xFF1E293B),
    bubbleSent: Color(0xFF2563EB),
    selectedTile: Color(0xFF172554),
    online: Color(0xFF10B981),
  );

  static AppColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? bubbleReceived,
    Color? bubbleSent,
    Color? selectedTile,
    Color? online,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      bubbleReceived: bubbleReceived ?? this.bubbleReceived,
      bubbleSent: bubbleSent ?? this.bubbleSent,
      selectedTile: selectedTile ?? this.selectedTile,
      online: online ?? this.online,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      bubbleReceived: Color.lerp(bubbleReceived, other.bubbleReceived, t)!,
      bubbleSent: Color.lerp(bubbleSent, other.bubbleSent, t)!,
      selectedTile: Color.lerp(selectedTile, other.selectedTile, t)!,
      online: Color.lerp(online, other.online, t)!,
    );
  }
}

ThemeData lightThemeData(BuildContext context) {
  final baseText = GoogleFonts.interTextTheme(ThemeData.light().textTheme)
      .apply(bodyColor: AppColors.light.textPrimary, displayColor: AppColors.light.textPrimary);

  return ThemeData.light(useMaterial3: true).copyWith(
    primaryColor: kPrimaryColor,
    scaffoldBackgroundColor: AppColors.light.canvas,
    cardColor: AppColors.light.surface,
    dividerColor: AppColors.light.border,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.light.surface,
      foregroundColor: AppColors.light.textPrimary,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: AppColors.light.textPrimary,
      ),
    ),
    iconTheme: IconThemeData(color: AppColors.light.textPrimary, size: 22),
    textTheme: baseText,
    colorScheme: const ColorScheme.light(
      primary: kPrimaryColor,
      onPrimary: Colors.white,
      secondary: kSecondaryColor,
      onSecondary: Colors.white,
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF0F172A),
      error: kErrorColor,
      onError: Colors.white,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.light.surface,
      selectedItemColor: kPrimaryColor,
      unselectedItemColor: AppColors.light.textMuted,
      selectedIconTheme: const IconThemeData(color: kPrimaryColor),
      showUnselectedLabels: true,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.light.surfaceMuted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: BorderSide(color: AppColors.light.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: BorderSide(color: AppColors.light.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
      ),
    ),
    extensions: const [AppColors.light],
  );
}

ThemeData darkThemeData(BuildContext context) {
  final baseText = GoogleFonts.interTextTheme(ThemeData.dark().textTheme)
      .apply(bodyColor: AppColors.dark.textPrimary, displayColor: AppColors.dark.textPrimary);

  return ThemeData.dark(useMaterial3: true).copyWith(
    primaryColor: kPrimaryColor,
    scaffoldBackgroundColor: AppColors.dark.canvas,
    cardColor: AppColors.dark.surface,
    dividerColor: AppColors.dark.border,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.dark.surface,
      foregroundColor: AppColors.dark.textPrimary,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: AppColors.dark.textPrimary,
      ),
    ),
    iconTheme: IconThemeData(color: AppColors.dark.textPrimary, size: 22),
    textTheme: baseText,
    colorScheme: const ColorScheme.dark(
      primary: kPrimaryColor,
      onPrimary: Colors.white,
      secondary: kSecondaryColor,
      onSecondary: Colors.white,
      surface: Color(0xFF111827),
      onSurface: Color(0xFFF8FAFC),
      error: kErrorColor,
      onError: Colors.white,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.dark.surface,
      selectedItemColor: kPrimaryColor,
      unselectedItemColor: AppColors.dark.textMuted,
      selectedIconTheme: const IconThemeData(color: kPrimaryColor),
      showUnselectedLabels: true,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.dark.surfaceMuted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: BorderSide(color: AppColors.dark.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: BorderSide(color: AppColors.dark.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
      ),
    ),
    extensions: const [AppColors.dark],
  );
}

const appBarTheme = AppBarTheme(centerTitle: false, elevation: 0);
