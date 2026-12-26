import 'package:flutter/material.dart';

class R {
  static const pembe = Color(0xFFE8527A);
  static const pembeAcik = Color(0xFFFFE3EB);
  static const krem = Color(0xFFFFF8F4);
  static const mint = Color(0xFF3E9A6E);
  static const mintAcik = Color(0xFFDFF5EA);
  static const mavi = Color(0xFF4B79C4);
  static const maviAcik = Color(0xFFE1EDFF);
  static const lavanta = Color(0xFF8365C9);
  static const lavantaAcik = Color(0xFFEDE5FF);
  static const turuncu = Color(0xFFC77A2E);
  static const turuncuAcik = Color(0xFFFFEBD6);
  static const metin = Color(0xFF43304F);
  static const soluk = Color(0xFF7A6A85);
  static const cizgi = Color(0xFFF1E6EC);
}

ThemeData tema() {
  final s = ColorScheme.fromSeed(seedColor: R.pembe, primary: R.pembe, surface: Colors.white, onSurface: R.metin, brightness: Brightness.light);
  const baslik = TextStyle(fontFamily: 'Baloo', color: R.metin, height: 1.2);
  final t = ThemeData(useMaterial3: true, colorScheme: s, fontFamily: 'Nunito', scaffoldBackgroundColor: R.krem);
  return t.copyWith(
    textTheme: t.textTheme.apply(bodyColor: R.metin, displayColor: R.metin).copyWith(
          headlineMedium: baslik.copyWith(fontSize: 28, fontWeight: FontWeight.w700),
          headlineSmall: baslik.copyWith(fontSize: 23, fontWeight: FontWeight.w700),
          titleLarge: baslik.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
          titleMedium: baslik.copyWith(fontSize: 17, fontWeight: FontWeight.w600),
          bodyLarge: const TextStyle(fontFamily: 'Nunito', fontSize: 16, color: R.metin, height: 1.45),
          bodyMedium: const TextStyle(fontFamily: 'Nunito', fontSize: 15, color: R.metin, height: 1.4),
          bodySmall: const TextStyle(fontFamily: 'Nunito', fontSize: 13, color: R.soluk, height: 1.35),
        ),
    appBarTheme: AppBarTheme(backgroundColor: R.krem, surfaceTintColor: Colors.transparent, elevation: 0, centerTitle: true, foregroundColor: R.metin, titleTextStyle: baslik.copyWith(fontSize: 21, fontWeight: FontWeight.w700)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(64, 54), padding: const EdgeInsets.symmetric(horizontal: 22), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), textStyle: const TextStyle(fontFamily: 'Baloo', fontSize: 17, fontWeight: FontWeight.w600))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 54), foregroundColor: R.pembe, side: const BorderSide(color: Color(0xFFF5B9CA), width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), textStyle: const TextStyle(fontFamily: 'Baloo', fontSize: 16, fontWeight: FontWeight.w600))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: R.pembe, textStyle: const TextStyle(fontFamily: 'Nunito', fontSize: 15, fontWeight: FontWeight.w700))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: const TextStyle(color: Color(0xFFA698B0)),
      labelStyle: const TextStyle(color: R.soluk),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: R.cizgi)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFFEADCE4))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: R.pembe, width: 1.6)),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: R.metin, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), contentTextStyle: const TextStyle(fontFamily: 'Nunito', fontSize: 15, color: Colors.white), actionTextColor: const Color(0xFFFFB3C7)),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: R.krem, surfaceTintColor: Colors.transparent, showDragHandle: true, shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32)))),
    dialogTheme: DialogThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)), titleTextStyle: baslik.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
    chipTheme: t.chipTheme.copyWith(backgroundColor: Colors.white, selectedColor: R.pembeAcik, side: const BorderSide(color: Color(0xFFEFE0E8)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), labelStyle: const TextStyle(fontFamily: 'Nunito', fontSize: 14, fontWeight: FontWeight.w700, color: R.metin), showCheckmark: false, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9)),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: R.pembeAcik,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith((d) => TextStyle(fontFamily: 'Nunito', fontSize: 12, fontWeight: FontWeight.w700, color: d.contains(WidgetState.selected) ? R.pembe : R.soluk)),
      iconTheme: WidgetStateProperty.resolveWith((d) => IconThemeData(color: d.contains(WidgetState.selected) ? R.pembe : R.soluk, size: 26)),
    ),
    dividerTheme: const DividerThemeData(color: R.cizgi, space: 1),
  );
}
