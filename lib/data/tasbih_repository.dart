import 'dart:async';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/dhikr.dart';
import '../models/tasbih_snapshot.dart';

/// SharedPreferences bilan yagona muloqot nuqtasi.
///
/// Disk kalitlari 2021-yilgi versiyadan **o'zgarmagan**. Ular hech qachon
/// qayta nomlanmaydi: Play Store'dagi mavjud foydalanuvchilarning hisoblagichi
/// aynan shu nomlar ostida saqlanadi. Ichki nom (`total`) va disk kaliti
/// (`allToSave`) farq qilishi normal — bu sinf aynan shu tarjima uchun bor.
class TasbihRepository {
  TasbihRepository(this._prefs);

  static const String keyIsDark = 'isDarkToSave';
  static const String keyCurrent = 'currentToSave';
  static const String keyTotal = 'allToSave';
  static const String keyDhikrIndex = 'textCountToSave';
  static const String keyCycleCount = 'textCountAllToSave';

  /// Yozishlarni birlashtirish oynasi.
  ///
  /// 2021-yilgi `changerPlus()` da `saveValues` ning to'rtta chaqiruv joyi
  /// bor, lekin ular bitta bosishda birga ishlamaydi: uchtasi bir-birini
  /// istisno qiluvchi shoxlarda, bittasi esa oxirida shartsiz. Demak har
  /// bosishda **2 marta** chaqiriladi — 2 × 5 = 10 ta yozuv. Yangi kod
  /// buning o'rniga bitta debounce qilingan yozuv qiladi.
  static const Duration writeDebounce = Duration(milliseconds: 300);

  final SharedPreferences _prefs;

  Timer? _debounceTimer;
  TasbihSnapshot? _pending;

  static Future<TasbihRepository> open() async {
    return TasbihRepository(await SharedPreferences.getInstance());
  }

  /// Diskdan holatni o'qiydi.
  ///
  /// Kalit yo'q, buzilgan yoki chegaradan tashqarida bo'lsa default qaytaradi —
  /// hech qachon exception tashlamaydi. 2021-yilgi kod bu yerda `!` ishlatib
  /// birinchi ochilishda crash qilardi, va `mapList[textCount]` ni chegara
  /// tekshiruvisiz o'qib RangeError xavfini yaratardi.
  TasbihSnapshot load() {
    return TasbihSnapshot(
      isDark: _prefs.getBool(keyIsDark) ?? false,
      current: math.max(0, _prefs.getInt(keyCurrent) ?? 0),
      total: math.max(0, _prefs.getInt(keyTotal) ?? 0),
      dhikrIndex: (_prefs.getInt(keyDhikrIndex) ?? 0).clamp(
        0,
        DhikrCatalog.all.length - 1,
      ),
      // `-1` — buzilgan qiymat emas, diskdagi **qonuniy** eski qiymat.
      // 2021-yilgi `changerPlus()` avval `textCountAll = -1` qilib saqlaydi,
      // so'ng `textCountAll++` qilib yana saqlaydi (main.dart, ~137-149).
      // Ikkala yozuv ham fire-and-forget: orada jarayon o'lsa, diskda `-1`
      // qoladi. Uni 0 ga ko'tarish tsikl aylanishini bir bosishga siljitadi.
      // `current`/`total` esa 0 da qoladi — bu assimetriya **ataylab**, uni
      // "bir xillik uchun" tenglashtirmang.
      cycleCount: math.max(-1, _prefs.getInt(keyCycleCount) ?? 0),
    );
  }

  /// Holatni debounce bilan saqlash uchun navbatga qo'yadi.
  void save(TasbihSnapshot snapshot) {
    _pending = snapshot;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(writeDebounce, flush);
  }

  /// Kutilayotgan yozuvni darhol diskka tushiradi.
  ///
  /// Ilova pauzaga o'tganda chaqiriladi — aks holda oxirgi bosishlar
  /// yo'qolishi mumkin.
  Future<void> flush() async {
    _debounceTimer?.cancel();
    _debounceTimer = null;

    final TasbihSnapshot? snapshot = _pending;
    if (snapshot == null) {
      return;
    }
    _pending = null;

    await Future.wait<bool>(<Future<bool>>[
      _prefs.setBool(keyIsDark, snapshot.isDark),
      _prefs.setInt(keyCurrent, snapshot.current),
      _prefs.setInt(keyTotal, snapshot.total),
      _prefs.setInt(keyDhikrIndex, snapshot.dhikrIndex),
      _prefs.setInt(keyCycleCount, snapshot.cycleCount),
    ]);
  }

  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }
}
