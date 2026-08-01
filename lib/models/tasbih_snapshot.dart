import 'package:flutter/foundation.dart';

/// Ilovaning diskka saqlanadigan to'liq holati.
///
/// Immutable — o'zgartirish uchun [copyWith] ishlatiladi. Bu 2021-yilgi
/// kodning eng katta muammosini oldini oladi: u holatni `StatefulWidget`
/// ning mutable maydonlarida saqlar edi.
@immutable
class TasbihSnapshot {
  const TasbihSnapshot({
    required this.isDark,
    required this.current,
    required this.total,
    required this.dhikrIndex,
    required this.cycleCount,
  });

  /// Birinchi ochilishdagi holat (disk bo'sh bo'lganda).
  static const TasbihSnapshot initial = TasbihSnapshot(
    isDark: false,
    current: 0,
    total: 0,
    dhikrIndex: 0,
    cycleCount: 0,
  );

  /// Qorong'i rejim yoqilganmi.
  final bool isDark;

  /// Ekranda ko'rsatiladigan hisob ("current/count" ning suratchisi).
  final int current;

  /// Ilova o'rnatilgandan beri umumiy bosishlar soni ("Жами:").
  final int total;

  /// [DhikrCatalog.all] ichidagi joriy zikr indeksi.
  final int dhikrIndex;

  /// Sikl ichidagi ichki hisoblagich.
  ///
  /// [current] dan farq qiladi: zikr almashganda `-1` ga qo'yilib darhol
  /// `0` ga oshiriladi. Bu 2021-yilgi mantiqning bir qismi — batafsil
  /// izoh uchun `TasbihController.increment()` ga qarang.
  final int cycleCount;

  TasbihSnapshot copyWith({
    bool? isDark,
    int? current,
    int? total,
    int? dhikrIndex,
    int? cycleCount,
  }) {
    return TasbihSnapshot(
      isDark: isDark ?? this.isDark,
      current: current ?? this.current,
      total: total ?? this.total,
      dhikrIndex: dhikrIndex ?? this.dhikrIndex,
      cycleCount: cycleCount ?? this.cycleCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TasbihSnapshot &&
          other.isDark == isDark &&
          other.current == current &&
          other.total == total &&
          other.dhikrIndex == dhikrIndex &&
          other.cycleCount == cycleCount;

  @override
  int get hashCode =>
      Object.hash(isDark, current, total, dhikrIndex, cycleCount);

  @override
  String toString() =>
      'TasbihSnapshot(isDark: $isDark, current: $current, total: $total, '
      'dhikrIndex: $dhikrIndex, cycleCount: $cycleCount)';
}
