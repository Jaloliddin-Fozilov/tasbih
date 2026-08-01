// `fake_async` to'g'ridan-to'g'ri bog'liqlik emas — u `flutter_test` orqali
// keladi va uni `pubspec.yaml` ga qo'shish shart emas. Lint shu bitta joyda
// ataylab susaytirilgan.
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/models/tasbih_snapshot.dart';

/// **Fixture qoidasi: beshta maydon hech qachon bir xil qiymat tutmasin.**
///
/// [TasbihRepository] ning yagona vazifasi — `TasbihSnapshot` maydonlarini
/// beshta disk kalitiga tarjima qilish. Agar ikkita maydon fixture ichida
/// teng qiymat tutsa, o'sha ikkalasining kalitini almashtirib yuborgan xato
/// hech qanday farq hosil qilmaydi: kuzatiladigan natija to'g'ri kod bilan
/// bir xil bo'lib chiqadi va test uni ko'rmaydi.
///
/// Bu nazariy xavf emas — bu sinf aynan shuning uchun bor: foydalanuvchining
/// sikl hisoblagichi (`textCountAllToSave`) ekrandagi hisoblagich
/// (`currentToSave`) ustiga jimgina yozilib ketishi.
///
/// Shuning uchun birdan ortiq maydon beradigan har bir test beshta **har
/// xil** qiymat ishlatadi. Xuddi shu qoida `test/models/models_test.dart`
/// da ham qo'llanilgan.

/// Yozish testlari uchun tayanch — beshta qiymat ham bir-biridan farq qiladi.
const TasbihSnapshot _writeFixture = TasbihSnapshot(
  isDark: true,
  current: 5,
  total: 42,
  dhikrIndex: 1,
  cycleCount: 7,
);

/// 2021-yilgi kod yozadigan, yangi kod umuman o'qimaydigan kalit.
const String _legacyCountKey = 'countToSave';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('load()', () {
    test('bo\'sh storage — default qiymatlar, crash yo\'q', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();

      expect(repository.load(), TasbihSnapshot.initial);
    });

    test('2021-yilgi ma\'lumot — har bir maydon o\'z kalitidan o\'qiladi',
        () async {
      // Amalda `currentToSave` va `textCountAllToSave` ko'pincha teng bo'ladi
      // (2021-yilgi `changerPlus()` ikkalasini bir bosishda oshiradi). Aynan
      // shu "realistik" fixture ikkala kalitni almashtirib yuborgan xatoni
      // ko'rinmas qilib qo'yardi, shuning uchun bu yerda ular ajratilgan.
      SharedPreferences.setMockInitialValues(<String, Object>{
        'isDarkToSave': true,
        'currentToSave': 12,
        'allToSave': 4321,
        'textCountToSave': 2,
        'textCountAllToSave': 7,
        // Eski, ishlatilmaydigan kalit — e'tiborsiz qoldirilishi kerak.
        _legacyCountKey: 33,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      final TasbihSnapshot snapshot = repository.load();

      expect(snapshot.isDark, isTrue, reason: 'isDarkToSave');
      expect(snapshot.current, 12, reason: 'currentToSave');
      expect(snapshot.total, 4321, reason: 'allToSave');
      expect(snapshot.dhikrIndex, 2, reason: 'textCountToSave');
      expect(snapshot.cycleCount, 7, reason: 'textCountAllToSave');
    });

    test('buzilgan dhikrIndex clamp qilinadi (RangeError bo\'lmaydi)',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'textCountToSave': 7,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      expect(repository.load().dhikrIndex, 3);
    });

    test('manfiy dhikrIndex nolga clamp qilinadi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'textCountToSave': -5,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      expect(repository.load().dhikrIndex, 0);
    });

    test('manfiy hisoblagichlar nolga tushiriladi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'currentToSave': -3,
        'allToSave': -99,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      final TasbihSnapshot snapshot = repository.load();

      expect(snapshot.current, 0);
      expect(snapshot.total, 0);
    });

    test('cycleCount -1 saqlanib qoladi (qonuniy eski qiymat)', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'textCountAllToSave': -1,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      expect(
        repository.load().cycleCount,
        -1,
        reason: '2021-yilgi changerPlus() inkrementdan oldin -1 yozadi; '
            'uni 0 ga ko\'tarish tsiklni bir bosishga siljitadi',
      );
    });

    test('cycleCount chegaradan past qiymat -1 ga clamp qilinadi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'textCountAllToSave': -5,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      expect(
        repository.load().cycleCount,
        -1,
        reason: 'chegara olib tashlanmagan, faqat -1 gacha pasaytirilgan',
      );
    });
  });

  group('save() / flush()', () {
    test('save() darhol yozmaydi, flush() beshta kalitni yozadi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      repository.save(_writeFixture);

      expect(
        prefs.getInt(TasbihRepository.keyTotal),
        isNull,
        reason: 'debounce tugamaguncha disk tegilmasligi kerak',
      );

      await repository.flush();

      expect(prefs.getBool(TasbihRepository.keyIsDark), isTrue);
      expect(prefs.getInt(TasbihRepository.keyCurrent), 5);
      expect(prefs.getInt(TasbihRepository.keyTotal), 42);
      expect(prefs.getInt(TasbihRepository.keyDhikrIndex), 1);
      expect(prefs.getInt(TasbihRepository.keyCycleCount), 7);
    });

    test('isDark: false ham diskka false bo\'lib tushadi', () async {
      // Diskda avval `true` turadi — demak bu haqiqiy round-trip, "kalit
      // umuman yo'q" holati emas. Faqat `true` ni tekshiradigan test
      // `setBool(keyIsDark, true)` deb qotirib qo'yilgan kodni ko'rmaydi.
      SharedPreferences.setMockInitialValues(<String, Object>{
        'isDarkToSave': true,
      });
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      repository.save(_writeFixture.copyWith(isDark: false));
      await repository.flush();

      expect(prefs.getBool(TasbihRepository.keyIsDark), isFalse);
      expect(prefs.getInt(TasbihRepository.keyCurrent), 5);
      expect(prefs.getInt(TasbihRepository.keyCycleCount), 7);
    });

    test('flush() ishlatilmaydigan eski kalitga tegmaydi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        _legacyCountKey: 33,
      });
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      repository.save(_writeFixture);
      await repository.flush();

      expect(
        prefs.getInt(_legacyCountKey),
        33,
        reason: 'shartnoma: yangi kod countToSave ni e\'tiborsiz qoldiradi, '
            'lekin hech qachon o\'chirmaydi',
      );
    });

    test('ketma-ket save\'lar bitta yozuvga birlashadi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      for (int i = 1; i <= 10; i++) {
        repository.save(_writeFixture.copyWith(total: 100 + i));
      }
      await repository.flush();

      expect(
        prefs.getInt(TasbihRepository.keyTotal),
        110,
        reason: 'faqat oxirgi holat yozilishi kerak',
      );
      expect(prefs.getInt(TasbihRepository.keyCurrent), 5);
      expect(prefs.getInt(TasbihRepository.keyCycleCount), 7);
    });

    test('kutilayotgan yozuv bo\'lmasa flush() zararsiz', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();

      await repository.flush();
      await repository.flush();
    });

    test('flush() `_pending` ni tozalaydi — ikkinchi flush qayta yozmaydi',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      repository.save(_writeFixture);
      await repository.flush();
      expect(prefs.getInt(TasbihRepository.keyTotal), 42);

      // Diskni boshqa yo'l bilan o'zgartiramiz.
      await prefs.setInt(TasbihRepository.keyTotal, 777);

      await repository.flush();

      expect(
        prefs.getInt(TasbihRepository.keyTotal),
        777,
        reason: 'kutilayotgan yozuv bo\'lmagach, ikkinchi flush eskirgan '
            'holatni qaytarib yozmasligi kerak',
      );
    });

    test('disk kalitlari 2021-yilgi nomlarda qoladi', () {
      expect(TasbihRepository.keyIsDark, 'isDarkToSave');
      expect(TasbihRepository.keyCurrent, 'currentToSave');
      expect(TasbihRepository.keyTotal, 'allToSave');
      expect(TasbihRepository.keyDhikrIndex, 'textCountToSave');
      expect(TasbihRepository.keyCycleCount, 'textCountAllToSave');
    });
  });

  // Bu guruh vaqtni soxta soat bilan haqiqatan ham o'tkazadi. Faqat `flush()`
  // orqali diskka boradigan testlar taymerning o'zini hech qachon ishga
  // tushirmaydi — ya'ni debounce mantig'i sinovsiz qoladi.
  //
  // Diqqat: quyidagi 299/300 ms **literal**, `writeDebounce` dan
  // hisoblanmagan. Konstantadan kelib chiqadigan test konstantaning o'zi
  // buzilganini (0 ms yoki 30 daqiqa) hech qachon sezmaydi — u har doim
  // "oyna tugadi" degan javobni oladi.
  group('debounce taymeri', () {
    test('writeDebounce e\'lon qilingan qiymatda qoladi', () {
      expect(
        TasbihRepository.writeDebounce,
        const Duration(milliseconds: 300),
        reason: 'quyidagi vaqt testlari aynan shu qiymatga bog\'langan',
      );
    });

    test('save() oyna tugagach flush()siz ham diskka yozadi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      fakeAsync((FakeAsync async) {
        repository.save(_writeFixture);
        expect(async.pendingTimers, hasLength(1));

        async.elapse(const Duration(milliseconds: 299));

        expect(
          prefs.getInt(TasbihRepository.keyTotal),
          isNull,
          reason: '300 ms tugamaguncha disk tegilmasligi kerak',
        );

        async.elapse(const Duration(milliseconds: 1));

        expect(
          prefs.getInt(TasbihRepository.keyTotal),
          42,
          reason: 'flush() chaqirilmasa ham taymer o\'zi yozishi kerak',
        );
        expect(prefs.getBool(TasbihRepository.keyIsDark), isTrue);
        expect(prefs.getInt(TasbihRepository.keyCurrent), 5);
        expect(prefs.getInt(TasbihRepository.keyDhikrIndex), 1);
        expect(prefs.getInt(TasbihRepository.keyCycleCount), 7);
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('har bir save() oldingi taymerni bekor qiladi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      fakeAsync((FakeAsync async) {
        // Har 100 ms da bitta bosish — 300 ms lik oyna hech qachon
        // tugamaydi, demak oraliq qiymatlarning bittasi ham diskka
        // chiqmasligi kerak.
        for (int i = 1; i <= 10; i++) {
          repository.save(_writeFixture.copyWith(total: 100 + i));
          async.elapse(const Duration(milliseconds: 100));

          expect(
            prefs.getInt(TasbihRepository.keyTotal),
            isNull,
            reason: '$i-chi save\'dan keyin ham disk tegilmagan bo\'lishi '
                'kerak — oldingi taymer bekor qilinadi',
          );
          expect(
            async.pendingTimers,
            hasLength(1),
            reason: '$i-chi save\'dan keyin faqat bitta taymer qolishi kerak',
          );
        }

        async.elapse(const Duration(milliseconds: 300));

        expect(
          prefs.getInt(TasbihRepository.keyTotal),
          110,
          reason: 'faqat oxirgi qiymat diskka chiqadi',
        );
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('flush() kutilayotgan taymerni bekor qiladi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      fakeAsync((FakeAsync async) {
        repository.save(_writeFixture);
        expect(async.pendingTimers, hasLength(1));

        repository.flush();
        async.flushMicrotasks();

        expect(prefs.getInt(TasbihRepository.keyTotal), 42);
        expect(
          async.pendingTimers,
          isEmpty,
          reason: 'flush() dan keyin osilib qolgan taymer qolmasligi kerak',
        );
      });
    });

    test('dispose() kutilayotgan yozuvni bekor qiladi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      fakeAsync((FakeAsync async) {
        repository.save(_writeFixture);
        expect(async.pendingTimers, hasLength(1));

        repository.dispose();

        expect(
          async.pendingTimers,
          isEmpty,
          reason: 'dispose() taymerni bekor qilishi kerak',
        );

        async.elapse(const Duration(seconds: 5));

        expect(
          prefs.getInt(TasbihRepository.keyTotal),
          isNull,
          reason: 'dispose() dan keyin oyna o\'tsa ham yozuv bo\'lmaydi',
        );
      });
    });
  });
}
