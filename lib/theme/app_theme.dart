import 'package:flutter/material.dart';

/// Ilovaning rang tokenlari.
///
/// Qiymatlar 2021-yilgi koddan aynan ko'chirilgan. Ularni o'zgartirish
/// foydalanuvchi ko'radigan ko'rinishni o'zgartiradi.
abstract final class AppColors {
  /// Asosiy fon va primary rang.
  static const Color navy = Color.fromRGBO(2, 25, 69, 1);

  /// Matn va ikonkalar rangi.
  static const Color gold = Color.fromRGBO(224, 191, 94, 1);

  /// Yarim shaffof panellar (zikr matni, "Жами:") foni.
  static const Color panel = Color(0xff021233);

  /// Qorong'i ekrandagi AppBar foni.
  static const Color darkAppBar = Color.fromARGB(31, 103, 103, 103);
}

/// Ilova temasi.
abstract final class AppTheme {
  /// Panellarning shaffoflik darajasi (`all.dart` va `listText.dart` dagi
  /// `withOpacity(0.8)` / `withOpacity(0.80)` — ikkalasi bir xil).
  static const double panelOpacity = 0.8;

  static ThemeData of({required bool isDark}) {
    return ThemeData(
      // Ilova 2021-yilda Material 2 da qurilgan. Zamonaviy Flutter'da
      // useMaterial3 default `true` bo'lib, u AppBar sarlavha uslubi
      // (M2: 20px w500, M3: 22px w400), elevation, surface tint va
      // typography'ni o'zgartiradi. Play'dagi versiya bilan bir xil
      // ko'rinish uchun M2 aniq qulflanadi.
      useMaterial3: false,
      fontFamily: 'Andika',
      primaryColor: AppColors.navy,
      scaffoldBackgroundColor: isDark ? Colors.black : AppColors.navy,
      textTheme: const TextTheme(
        // Material 3 da `bodyText2` shu nomga o'zgargan.
        bodyMedium: TextStyle(color: AppColors.gold),
      ),
    );
  }
}
