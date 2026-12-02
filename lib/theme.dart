import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const forest = Color(0xFF1F4D3A);
  static const sage = Color(0xFFD6E2C6);
  static const blue = Color(0xFF1D6FA5);
  static const amber = Color(0xFFB45309);
  static const cream = Color(0xFFF6F3EC);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      primary: AppColors.forest,
      secondary: AppColors.blue,
      tertiary: AppColors.amber,
    ),
    scaffoldBackgroundColor: AppColors.sage,
  );
  return base.copyWith(
    textTheme: GoogleFonts.golosTextTextTheme(base.textTheme),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.sage,
      foregroundColor: AppColors.forest,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.cream,
      indicatorColor: AppColors.forest,
    ),
  );
}
