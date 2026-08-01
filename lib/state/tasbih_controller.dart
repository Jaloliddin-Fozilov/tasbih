import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

import '../data/tasbih_repository.dart';
import '../models/dhikr.dart';
import '../models/tasbih_snapshot.dart';

/// Vibratsiya chaqiruvi. Testlarda plugin'siz almashtiriladi.
typedef VibrateCallback = void Function(int milliseconds);

void _defaultVibrate(int milliseconds) {
  Vibration.vibrate(duration: milliseconds);
}

/// Ilovaning butun biznes logikasi.
///
/// Ikkita alohida notifier saqlaydi:
/// * [state] — har qanday hisoblagich o'zgarganda xabar beradi
/// * [isDark] — faqat theme almashganda xabar beradi
///
/// Ajratilgani bejiz emas: `MaterialApp` faqat [isDark] ga obuna bo'ladi,
/// shuning uchun har bosishda butun daraxt emas, faqat raqam qayta quriladi.
class TasbihController {
  /// Nomlangan parametrlar chaqiruv joyida `repository:` va `vibrate:` bo'lib
  /// qoladi — Dart private maydon uchun initializing formal'ning ochiq nomini
  /// (pastki chiziqsiz) ishlatadi. Shu sabab `prefer_initializing_formals`
  /// bajarilgan holda ham public API o'zgarmaydi.
  TasbihController({
    required this._repository,
    required TasbihSnapshot initial,
    this._vibrate = _defaultVibrate,
  })  : state = ValueNotifier<TasbihSnapshot>(initial),
        isDark = ValueNotifier<bool>(initial.isDark);

  /// Zikr almashganda beriladigan vibratsiya davomiyligi.
  static const int dhikrChangeVibrationMs = 350;

  /// Reset bosilganda beriladigan vibratsiya davomiyligi.
  static const int resetVibrationMs = 500;

  final TasbihRepository _repository;
  final VibrateCallback _vibrate;

  /// Hisoblagichlar holati.
  final ValueNotifier<TasbihSnapshot> state;

  /// Theme holati. `ValueNotifier` qiymat haqiqatan o'zgargandagina
  /// xabar bergani uchun `MaterialApp` ortiqcha qayta qurilmaydi.
  final ValueNotifier<bool> isDark;

  TasbihSnapshot get snapshot => state.value;

  Dhikr get currentDhikr => DhikrCatalog.all[snapshot.dhikrIndex];

  void _update(TasbihSnapshot next) {
    state.value = next;
    isDark.value = next.isDark;
    _repository.save(next);
  }

  /// Asosiy tasbih tugmasi bosilganda.
  ///
  /// Mantiq 2021-yilgi `changerPlus()` dan **bir xil** ko'chirilgan, shu
  /// jumladan `cycleCount = -1` qadami ham (u darhol `+1` bilan `0` ga
  /// aylanadi). Buni "soddalashtirish" ekrandagi hisobni o'zgartiradi:
  ///
  /// * 33 lik zikr `0/33` dan `32/33` gacha ko'rsatadi, `33/33` hech qachon
  ///   ko'rinmaydi
  /// * to'liq sikl qaytganda `cycleCount` 1 dan boshlanadi, shuning uchun
  ///   ikkinchi aylanada birinchi zikr bir bosish qisqa bo'ladi
  ///
  /// Ikkalasi ham unit testlar bilan qulflangan — spec 5.5-bo'limiga qarang.
  void increment() {
    int current = snapshot.current;
    int dhikrIndex = snapshot.dhikrIndex;
    int cycleCount = snapshot.cycleCount;

    if (cycleCount < DhikrCatalog.all[dhikrIndex].count - 1) {
      current++;
    } else if (dhikrIndex >= DhikrCatalog.all.length - 1) {
      dhikrIndex = 0;
      current = 0;
      cycleCount = 0;
      _vibrate(dhikrChangeVibrationMs);
    } else {
      dhikrIndex++;
      current = 0;
      cycleCount = -1;
      _vibrate(dhikrChangeVibrationMs);
    }

    _update(
      snapshot.copyWith(
        current: current,
        dhikrIndex: dhikrIndex,
        cycleCount: cycleCount + 1,
        total: snapshot.total + 1,
      ),
    );
  }

  /// Qorong'i ekranda bosilganda: faqat umumiy hisob oshadi.
  void incrementTotalOnly() {
    _update(snapshot.copyWith(total: snapshot.total + 1));
  }

  /// Reset tugmasi. Theme tanlovi saqlanadi.
  void reset() {
    _vibrate(resetVibrationMs);
    _update(
      snapshot.copyWith(
        current: 0,
        total: 0,
        dhikrIndex: 0,
        cycleCount: 0,
      ),
    );
  }

  /// Dialogdan zikr tanlanganda.
  ///
  /// `cycleCount` ataylab tegilmaydi — 2021-yilgi `selectText` shunday
  /// ishlagan.
  void selectDhikr(int index) {
    if (index < 0 || index >= DhikrCatalog.all.length) {
      return;
    }
    _update(snapshot.copyWith(dhikrIndex: index, current: 0));
  }

  void toggleTheme() {
    _update(snapshot.copyWith(isDark: !snapshot.isDark));
  }

  /// Kutilayotgan yozuvni darhol diskka tushiradi.
  Future<void> flush() => _repository.flush();

  void dispose() {
    state.dispose();
    isDark.dispose();
    _repository.dispose();
  }
}
