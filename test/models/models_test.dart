import 'package:flutter_test/flutter_test.dart';
import 'package:tasbih/models/dhikr.dart';
import 'package:tasbih/models/tasbih_snapshot.dart';

/// Testlar uchun tayanch snapshot.
///
/// Beshta maydonning qiymatlari ataylab bir-biridan farq qiladi — shunda
/// bitta maydonni almashtirish har doim haqiqiy farq hosil qiladi va
/// maydonlarni chalkashtirib yuboradigan xato yashirinib qola olmaydi.
///
/// `hashCode` larning farq qilishi umuman olganda majburiy emas (to'qnashuv
/// qonuniy), lekin quyidagi aniq qiymatlar uchun tekshirilgan: bironta ham
/// juftlik to'qnashmaydi. Qiymatlar o'zgartirilsa, buni qayta tekshirish kerak.
const TasbihSnapshot _base = TasbihSnapshot(
  isDark: false,
  current: 5,
  total: 100,
  dhikrIndex: 2,
  cycleCount: 7,
);

/// [TasbihSnapshot] maydonlarini `==` ga tayanmasdan solishtirish uchun.
///
/// `copyWith` testlari sinfning o'z `==` operatoriga tayanmasligi kerak: aks
/// holda buzilgan `==` buzilgan `copyWith` ni yashirib yuborishi mumkin edi.
List<Object> _fieldsOf(TasbihSnapshot s) => <Object>[
  s.isDark,
  s.current,
  s.total,
  s.dhikrIndex,
  s.cycleCount,
];

void main() {
  group('DhikrCatalog', () {
    test('to\'rtta zikrdan iborat', () {
      expect(DhikrCatalog.all, hasLength(4));
    });

    test('takror sonlari 2021-yilgi qiymatlarda', () {
      expect(DhikrCatalog.all.map((Dhikr d) => d.count).toList(), <int>[
        33,
        33,
        33,
        1,
      ]);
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

  group('Dhikr', () {
    test('bir xil maydonli ikki zikr teng', () {
      final Dhikr a = DhikrCatalog.all[0];
      final Dhikr b = Dhikr(count: a.count, text: a.text);

      // `const` nusxalar kanonizatsiya qilinadi, shuning uchun `b` ataylab
      // ish vaqtida quriladi: aks holda test `identical` qisqa yo'li orqali
      // o'tib ketar va maydonlarni solishtirish umuman sinalmas edi.
      expect(identical(a, b), isFalse);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('count farq qilsa teng emas', () {
      final Dhikr a = DhikrCatalog.all[0];
      final Dhikr b = Dhikr(count: a.count + 1, text: a.text);

      expect(a, isNot(equals(b)));
      expect(a.hashCode, isNot(equals(b.hashCode)));
    });

    test('matn farq qilsa teng emas', () {
      final Dhikr a = DhikrCatalog.all[0];
      final Dhikr b = Dhikr(count: a.count, text: DhikrCatalog.all[1].text);

      expect(b.count, equals(a.count));
      expect(b.text, isNot(equals(a.text)));
      expect(a, isNot(equals(b)));
      expect(a.hashCode, isNot(equals(b.hashCode)));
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

    test('copyWith argumentsiz teng nusxa qaytaradi', () {
      final TasbihSnapshot copy = _base.copyWith();

      // Yangi obyekt, lekin teng: `==` ni `identical` qisqa yo'lisiz sinaydi.
      expect(identical(_base, copy), isFalse);
      expect(_fieldsOf(copy), _fieldsOf(_base));
      expect(copy, equals(_base));
      expect(copy.hashCode, equals(_base.hashCode));
    });

    test('copyWith isDark maydonini o\'zgartiradi', () {
      expect(_fieldsOf(_base.copyWith(isDark: true)), <Object>[
        true,
        5,
        100,
        2,
        7,
      ]);
    });

    test('copyWith current maydonini o\'zgartiradi', () {
      expect(_fieldsOf(_base.copyWith(current: 6)), <Object>[
        false,
        6,
        100,
        2,
        7,
      ]);
    });

    test('copyWith total maydonini o\'zgartiradi', () {
      expect(_fieldsOf(_base.copyWith(total: 101)), <Object>[
        false,
        5,
        101,
        2,
        7,
      ]);
    });

    test('copyWith dhikrIndex maydonini o\'zgartiradi', () {
      expect(_fieldsOf(_base.copyWith(dhikrIndex: 3)), <Object>[
        false,
        5,
        100,
        3,
        7,
      ]);
    });

    test('copyWith cycleCount maydonini o\'zgartiradi', () {
      expect(_fieldsOf(_base.copyWith(cycleCount: 8)), <Object>[
        false,
        5,
        100,
        2,
        8,
      ]);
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

    test('isDark farq qilsa teng emas', () {
      const TasbihSnapshot other = TasbihSnapshot(
        isDark: true,
        current: 5,
        total: 100,
        dhikrIndex: 2,
        cycleCount: 7,
      );

      expect(_base, isNot(equals(other)));
      expect(_base.hashCode, isNot(equals(other.hashCode)));
    });

    test('current farq qilsa teng emas', () {
      const TasbihSnapshot other = TasbihSnapshot(
        isDark: false,
        current: 6,
        total: 100,
        dhikrIndex: 2,
        cycleCount: 7,
      );

      expect(_base, isNot(equals(other)));
      expect(_base.hashCode, isNot(equals(other.hashCode)));
    });

    test('total farq qilsa teng emas', () {
      const TasbihSnapshot other = TasbihSnapshot(
        isDark: false,
        current: 5,
        total: 101,
        dhikrIndex: 2,
        cycleCount: 7,
      );

      expect(_base, isNot(equals(other)));
      expect(_base.hashCode, isNot(equals(other.hashCode)));
    });

    test('dhikrIndex farq qilsa teng emas', () {
      const TasbihSnapshot other = TasbihSnapshot(
        isDark: false,
        current: 5,
        total: 100,
        dhikrIndex: 3,
        cycleCount: 7,
      );

      expect(_base, isNot(equals(other)));
      expect(_base.hashCode, isNot(equals(other.hashCode)));
    });

    test('cycleCount farq qilsa teng emas', () {
      const TasbihSnapshot other = TasbihSnapshot(
        isDark: false,
        current: 5,
        total: 100,
        dhikrIndex: 2,
        cycleCount: 8,
      );

      expect(_base, isNot(equals(other)));
      expect(_base.hashCode, isNot(equals(other.hashCode)));
    });
  });
}
