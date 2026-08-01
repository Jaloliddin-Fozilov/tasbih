import 'package:flutter_test/flutter_test.dart';
import 'package:tasbih/models/dhikr.dart';
import 'package:tasbih/models/tasbih_snapshot.dart';

void main() {
  group('DhikrCatalog', () {
    test('to\'rtta zikrdan iborat', () {
      expect(DhikrCatalog.all, hasLength(4));
    });

    test('takror sonlari 2021-yilgi qiymatlarda', () {
      expect(
        DhikrCatalog.all.map((Dhikr d) => d.count).toList(),
        <int>[33, 33, 33, 1],
      );
    });

    test('matnlar 2021-yilgi qiymatlarda', () {
      expect(DhikrCatalog.all[0].text, 'Субҳааналлоҳ');
      expect(DhikrCatalog.all[1].text, 'Алҳамдулиллааҳ');
      expect(DhikrCatalog.all[2].text, 'Аллоҳу Акбар');
      expect(
        DhikrCatalog.all[3].text,
        'Лаа илааҳа иллаллоҳу ваҳдаҳув лаа шарийка лаҳ, лаҳул мулку ва '
        'лаҳул ҳамду ва ҳува ъалаа кулли шайъин қодийр',
      );
    });
  });

  group('TasbihSnapshot', () {
    test('initial hamma hisoblagichni nolda boshlaydi', () {
      expect(TasbihSnapshot.initial.isDark, isFalse);
      expect(TasbihSnapshot.initial.current, 0);
      expect(TasbihSnapshot.initial.total, 0);
      expect(TasbihSnapshot.initial.dhikrIndex, 0);
      expect(TasbihSnapshot.initial.cycleCount, 0);
    });

    test('copyWith faqat berilgan maydonni o\'zgartiradi', () {
      const TasbihSnapshot base = TasbihSnapshot(
        isDark: false,
        current: 5,
        total: 100,
        dhikrIndex: 2,
        cycleCount: 5,
      );

      final TasbihSnapshot next = base.copyWith(current: 6);

      expect(next.current, 6);
      expect(next.isDark, base.isDark);
      expect(next.total, base.total);
      expect(next.dhikrIndex, base.dhikrIndex);
      expect(next.cycleCount, base.cycleCount);
    });

    test('bir xil qiymatli ikki snapshot teng', () {
      const TasbihSnapshot a = TasbihSnapshot(
        isDark: true,
        current: 1,
        total: 2,
        dhikrIndex: 3,
        cycleCount: 0,
      );
      const TasbihSnapshot b = TasbihSnapshot(
        isDark: true,
        current: 1,
        total: 2,
        dhikrIndex: 3,
        cycleCount: 0,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });
}
