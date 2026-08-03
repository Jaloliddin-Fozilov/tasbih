import 'package:flutter/foundation.dart';

/// Bitta zikr: ekranda ko'rsatiladigan matn va uning bir sikldagi takrori.
@immutable
class Dhikr {
  const Dhikr({required this.count, required this.text});

  /// Bir sikldagi takrorlanish soni (ekranda "current/count" ning maxraji).
  final int count;

  /// Ekranda ko'rsatiladigan matn.
  final String text;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Dhikr && other.count == count && other.text == text;

  @override
  int get hashCode => Object.hash(count, text);

  @override
  String toString() => 'Dhikr(count: $count, text: $text)';
}

/// Ilovadagi zikrlar ro'yxati.
///
/// Matnlar va sonlar 2021-yilgi `main.dart` dagi `mapList` dan **o'zgarmagan**
/// holda ko'chirilgan. Ularni tahrirlash foydalanuvchi ko'radigan matnni
/// o'zgartiradi va spec'ning "UI o'zgarmaydi" cheklovini buzadi.
abstract final class DhikrCatalog {
  static const List<Dhikr> all = <Dhikr>[
    Dhikr(count: 33, text: 'Субҳааналлоҳ'),
    Dhikr(count: 33, text: 'Алҳамдулиллааҳ'),
    Dhikr(count: 33, text: 'Аллоҳу Акбар'),
    Dhikr(
      count: 1,
      text:
          'Лаа илааҳа иллаллоҳу ваҳдаҳув лаа шарийка лаҳ, лаҳул мулку ва '
          'лаҳул ҳамду ва ҳува ъалаа кулли шайъин қодийр',
    ),
  ];
}
