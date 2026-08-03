// `fake_async` to'g'ridan-to'g'ri bog'liqlik emas — u `flutter_test` orqali
// keladi va uni `pubspec.yaml` ga qo'shish shart emas. Lint shu bitta joyda
// ataylab susaytirilgan.
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/models/dhikr.dart';
import 'package:tasbih/models/tasbih_snapshot.dart';
import 'package:tasbih/state/tasbih_controller.dart';

/// **Fixture qoidasi: beshta maydon hech qachon bir xil qiymat tutmasin.**
///
/// `TasbihSnapshot` ning to'rtta `int` maydoni bir xil shaklda — controller
/// ichida bittasining o'rniga ikkinchisi yozilib ketishi mumkin. Agar
/// fixture ichida ikkita maydon teng qiymat tutsa, o'sha ikkalasini
/// almashtirib yuborgan xato hech qanday farq hosil qilmaydi: kuzatiladigan
/// natija to'g'ri kod bilan bir xil bo'lib chiqadi va test uni ko'rmaydi.
///
/// Bu nazariy xavf emas. Amalda `currentToSave` va `textCountAllToSave`
/// ko'pincha teng bo'ladi (2021-yilgi `changerPlus()` ikkalasini bir bosishda
/// oshiradi), shuning uchun "realistik" fixture aynan shu ikkalasini yopib
/// qo'yadi — `incrementTotalOnly()` ichiga `cycleCount = current` deb
/// yozilgan xato bu yerdagi to'rtta fixture'ning hech biriga ko'rinmas edi.
///
/// Shuning uchun birdan ortiq maydon beradigan har bir test to'rtta **har
/// xil** son ishlatadi, `isDark` esa ikkala qiymatda ham sinaladi. Xuddi shu
/// qoida `test/data/tasbih_repository_test.dart` va
/// `test/models/models_test.dart` da ham qo'llanilgan.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TasbihRepository repository;
  late TasbihController controller;
  late List<int> vibrations;
  late bool isDisposed;

  Future<void> build({
    Map<String, Object> stored = const <String, Object>{},
  }) async {
    SharedPreferences.setMockInitialValues(stored);
    repository = await TasbihRepository.open();
    vibrations = <int>[];
    isDisposed = false;
    controller = TasbihController(
      repository: repository,
      initial: repository.load(),
      vibrate: vibrations.add,
    );
  }

  /// `ValueNotifier.dispose()` ikkinchi marta chaqirilsa assertion tashlaydi,
  /// shuning uchun `dispose()` ning o'zini sinaydigan testdan keyin
  /// `tearDown` uni qayta chaqirmasligi kerak.
  void disposeController() {
    if (isDisposed) {
      return;
    }
    isDisposed = true;
    controller.dispose();
  }

  tearDown(disposeController);

  group('boshlang\'ich holat', () {
    test('bo\'sh storage — hamma narsa nolda', () async {
      await build();

      expect(controller.snapshot, TasbihSnapshot.initial);
      expect(controller.currentDhikr, DhikrCatalog.all[0]);
    });
  });

  group('increment()', () {
    test('birinchi bosish current va total ni oshiradi', () async {
      await build();

      controller.increment();

      expect(controller.snapshot.current, 1);
      expect(controller.snapshot.total, 1);
      expect(controller.snapshot.cycleCount, 1);
      expect(controller.snapshot.dhikrIndex, 0);
      expect(vibrations, isEmpty);
    });

    test('32 bosishdan keyin ekran 32/33 ko\'rsatadi', () async {
      await build();

      for (int i = 0; i < 32; i++) {
        controller.increment();
      }

      expect(controller.snapshot.current, 32);
      expect(controller.snapshot.dhikrIndex, 0);
    });

    test(
      '33-bosish keyingi zikrga o\'tadi va 33/33 hech qachon ko\'rinmaydi',
      () async {
        await build();

        final List<int> shown = <int>[];
        for (int i = 0; i < 33; i++) {
          controller.increment();
          shown.add(controller.snapshot.current);
        }

        // Bu 2021-yilgi xatti-harakat. Spec 5.5-bo'limi bo'yicha ataylab
        // saqlangan — "tuzatish" foydalanuvchi ko'radigan hisobni o'zgartiradi.
        expect(shown, isNot(contains(33)));
        expect(shown.last, 0);
        expect(controller.snapshot.dhikrIndex, 1);
        expect(controller.snapshot.cycleCount, 0);
        expect(controller.snapshot.total, 33);
        expect(vibrations, <int>[TasbihController.dhikrChangeVibrationMs]);
      },
    );

    test('100 bosishdan keyin sikl birinchi zikrga qaytadi', () async {
      await build();

      for (int i = 0; i < 100; i++) {
        controller.increment();
      }

      expect(controller.snapshot.dhikrIndex, 0);
      expect(controller.snapshot.total, 100);
      // Reset shohobchasi cycleCount ni 0 ga qo'yib darhol 1 ga oshiradi.
      expect(controller.snapshot.cycleCount, 1);
      expect(controller.snapshot.current, 0);
    });

    test(
      'ikkinchi aylanada birinchi zikr 31 da to\'xtaydi (2021 off-by-one)',
      () async {
        await build();

        for (int i = 0; i < 131; i++) {
          controller.increment();
        }

        // 101–131-bosishlar current ni 1..31 qiladi, 32 emas: siklni
        // boshlagan cycleCount 0 emas, 1 edi. Bu ataylab saqlangan.
        expect(controller.snapshot.current, 31);
        expect(controller.snapshot.dhikrIndex, 0);
      },
    );

    test('oxirgi zikr (count 1) bitta bosishda tugaydi', () async {
      // `currentToSave` ataylab nol emas: aks holda "current nollandi" degan
      // tekshiruv hech nima isbotlamasdi — u avvaldan nol bo'lardi.
      // `textCountAllToSave: 0` esa aynan `0 < count - 1` chegarasini ushlab
      // turadi, count 1 lik zikrni birinchi bosishdayoq aylantiradigan shart.
      await build(
        stored: <String, Object>{
          'isDarkToSave': true,
          'currentToSave': 8,
          'allToSave': 99,
          'textCountToSave': 3,
          'textCountAllToSave': 0,
        },
      );

      controller.increment();

      expect(controller.snapshot.dhikrIndex, 0);
      expect(controller.snapshot.current, 0);
      expect(controller.snapshot.cycleCount, 1);
      expect(controller.snapshot.total, 100);
      expect(controller.snapshot.isDark, isTrue);
      expect(vibrations, <int>[TasbihController.dhikrChangeVibrationMs]);
    });

    test(
      'cycleCount -1 dan bosish joriy zikrda qoladi, vibratsiya bermaydi',
      () async {
        // `(dhikrIndex: 3, cycleCount: -1)` — qurilmada haqiqatan uchraydigan
        // holat. 2021-yilgi `changerPlus()` avval `textCountAll = -1` yozadi,
        // so'ng uni `0` qilib qayta yozadi; ikkala yozuv ham fire-and-forget,
        // shuning uchun orada jarayon o'lsa diskda `-1` qoladi. Repository uni
        // ataylab saqlab qoladi (`test/data/tasbih_repository_test.dart`).
        //
        // Aynan shu holat `increment()` ning birinchi ikki shohobchasini
        // ajratadi: `cycleCount < count - 1` (-1 < 0 — rost) birinchi
        // tekshirilishi shart. Shohobchalar joyi almashsa,
        // `dhikrIndex >= all.length - 1` (3 >= 3) oldin ishlab ketadi va
        // foydalanuvchi bosgan zikr o'rniga birinchi zikrga sakraydi.
        await build(
          stored: <String, Object>{
            'isDarkToSave': true,
            'currentToSave': 0,
            'allToSave': 4321,
            'textCountToSave': 3,
            'textCountAllToSave': -1,
          },
        );

        controller.increment();

        expect(controller.snapshot.current, 1);
        expect(
          controller.snapshot.dhikrIndex,
          3,
          reason: 'zikr almashmasligi kerak',
        );
        expect(controller.snapshot.cycleCount, 0);
        expect(controller.snapshot.total, 4322);
        expect(
          vibrations,
          isEmpty,
          reason: 'zikr almashmagach 350 ms vibratsiya ham bo\'lmaydi',
        );
      },
    );
  });

  group('incrementTotalOnly()', () {
    test('faqat total oshadi, boshqa hech narsa o\'zgarmaydi', () async {
      // `currentToSave` va `textCountAllToSave` ataylab teng emas: teng
      // bo'lganda `cycleCount = current` deb yozilgan xato ko'rinmas edi.
      await build(
        stored: <String, Object>{
          'isDarkToSave': true,
          'currentToSave': 8,
          'allToSave': 4321,
          'textCountToSave': 2,
          'textCountAllToSave': 13,
        },
      );

      controller.incrementTotalOnly();

      expect(controller.snapshot.total, 4322);
      expect(controller.snapshot.current, 8);
      expect(controller.snapshot.dhikrIndex, 2);
      expect(controller.snapshot.cycleCount, 13);
      expect(controller.snapshot.isDark, isTrue);
      expect(vibrations, isEmpty);
    });
  });

  group('reset()', () {
    test('hamma hisoblagichni nollaydi va 500ms vibratsiya beradi', () async {
      await build(
        stored: <String, Object>{
          'isDarkToSave': false,
          'currentToSave': 12,
          'allToSave': 500,
          'textCountToSave': 2,
          'textCountAllToSave': 7,
        },
      );

      controller.reset();

      expect(controller.snapshot.current, 0);
      expect(controller.snapshot.total, 0);
      expect(controller.snapshot.dhikrIndex, 0);
      expect(controller.snapshot.cycleCount, 0);
      expect(controller.snapshot.isDark, isFalse);
      expect(vibrations, <int>[TasbihController.resetVibrationMs]);
    });

    test('theme tanlovini saqlaydi', () async {
      // Hisoblagichlar ataylab noldan farqli: nol fixture'da `reset()` umuman
      // hech nima qilmasa ham "theme saqlandi" degan tekshiruv o'tib ketardi.
      await build(
        stored: <String, Object>{
          'isDarkToSave': true,
          'currentToSave': 9,
          'allToSave': 4321,
          'textCountToSave': 3,
          'textCountAllToSave': 14,
        },
      );

      controller.reset();

      expect(controller.snapshot.isDark, isTrue);
      expect(controller.isDark.value, isTrue);
      // Reset haqiqatan ishlagani — theme tekshiruvi bo'sh o'tmasligi uchun.
      expect(controller.snapshot.current, 0);
      expect(controller.snapshot.total, 0);
      expect(controller.snapshot.dhikrIndex, 0);
      expect(controller.snapshot.cycleCount, 0);
    });
  });

  group('selectDhikr()', () {
    test(
      'indeksni o\'rnatadi, current ni nollaydi, qolganiga tegmaydi',
      () async {
        await build(
          stored: <String, Object>{
            'isDarkToSave': true,
            'currentToSave': 15,
            'allToSave': 4321,
            'textCountToSave': 1,
            'textCountAllToSave': 7,
          },
        );

        controller.selectDhikr(2);

        expect(controller.snapshot.dhikrIndex, 2);
        expect(controller.snapshot.current, 0);
        // 2021-yilgi selectText cycleCount ga tegmasdi.
        expect(controller.snapshot.cycleCount, 7);
        // "Жами:" umrbod hisoblagich — zikr tanlash uni nollamaydi.
        expect(
          controller.snapshot.total,
          4321,
          reason: 'zikr tanlash umumiy hisobni o\'chirib yubormasligi kerak',
        );
        expect(controller.snapshot.isDark, isTrue);
      },
    );

    test('chegaradan tashqari indeks e\'tiborsiz qoldiriladi', () async {
      await build(
        stored: <String, Object>{
          'isDarkToSave': true,
          'currentToSave': 11,
          'allToSave': 4321,
          'textCountToSave': 2,
          'textCountAllToSave': 7,
        },
      );

      controller.selectDhikr(99);
      controller.selectDhikr(-1);

      expect(controller.snapshot.dhikrIndex, 2);
      expect(
        controller.snapshot.current,
        11,
        reason: 'rad etilgan tanlov current ni ham nollamasligi kerak',
      );
    });

    test('ro\'yxat uzunligiga teng indeks rad etiladi', () async {
      // 99 va -1 chegaradan uzoq — ular `>=` ni `>` dan ajrata olmaydi.
      // Ikkala shartni faqat `all.length` ning o'zi ajratadi: `>=` uni rad
      // etadi, `>` esa o'tkazib yuboradi va `DhikrCatalog.all[4]` da
      // RangeError beradigan holat saqlanadi.
      await build(
        stored: <String, Object>{
          'isDarkToSave': true,
          'currentToSave': 6,
          'allToSave': 4321,
          'textCountToSave': 1,
          'textCountAllToSave': 9,
        },
      );

      controller.selectDhikr(DhikrCatalog.all.length);

      expect(controller.snapshot.dhikrIndex, 1);
      expect(controller.snapshot.current, 6);
      expect(controller.currentDhikr, DhikrCatalog.all[1]);
    });
  });

  group('toggleTheme()', () {
    test('isDark ni teskarilaydi', () async {
      await build();

      controller.toggleTheme();

      expect(controller.snapshot.isDark, isTrue);
      expect(controller.isDark.value, isTrue);
    });

    test('isDark notifier faqat theme o\'zgarganda xabar beradi', () async {
      await build();

      int themeNotifications = 0;
      controller.isDark.addListener(() => themeNotifications++);

      controller.increment();
      controller.increment();
      expect(themeNotifications, 0);

      controller.toggleTheme();
      expect(themeNotifications, 1);
    });
  });

  // Controller holatni faqat xotirada emas, diskda ham o'zgartirishi kerak.
  // Bu guruhsiz `_update()` dan `_repository.save()` chaqiruvi butunlay
  // yo'qolgan bo'lsa ham butun suite yashil qolardi — qurilmada esa har bir
  // bosish ilova qayta ochilganda yo'qolib ketardi.
  group('diskka saqlash', () {
    test(
      'increment() + flush() beshta kalitni 2021-yilgi nomlar ostida yozadi',
      () async {
        await build(
          stored: <String, Object>{
            'isDarkToSave': true,
            'currentToSave': 8,
            'allToSave': 4321,
            'textCountToSave': 1,
            'textCountAllToSave': 12,
          },
        );
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        controller.increment();

        expect(
          prefs.getInt(TasbihRepository.keyTotal),
          4321,
          reason: 'debounce oynasi tugamaguncha disk eski qiymatda qoladi',
        );

        await controller.flush();

        // Beshta kutilayotgan qiymat ham fixture'dagidan farq qiladi, shuning
        // uchun "yozuv umuman bo'lmadi" holati har bir qatorda ko'rinadi.
        expect(
          prefs.getBool(TasbihRepository.keyIsDark),
          isTrue,
          reason: 'isDarkToSave',
        );
        expect(
          prefs.getInt(TasbihRepository.keyCurrent),
          9,
          reason: 'currentToSave',
        );
        expect(
          prefs.getInt(TasbihRepository.keyTotal),
          4322,
          reason: 'allToSave',
        );
        expect(
          prefs.getInt(TasbihRepository.keyDhikrIndex),
          1,
          reason: 'textCountToSave',
        );
        expect(
          prefs.getInt(TasbihRepository.keyCycleCount),
          13,
          reason: 'textCountAllToSave',
        );
      },
    );

    test('dispose() kutilayotgan yozuvni bekor qiladi', () async {
      await build(
        stored: <String, Object>{
          'isDarkToSave': true,
          'currentToSave': 8,
          'allToSave': 4321,
          'textCountToSave': 1,
          'textCountAllToSave': 12,
        },
      );
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      fakeAsync((FakeAsync async) {
        controller.increment();

        expect(controller.snapshot.total, 4322);
        expect(
          async.pendingTimers,
          hasLength(1),
          reason: 'har bir o\'zgarish repository\'da debounce taymer ochadi',
        );

        disposeController();

        expect(
          async.pendingTimers,
          isEmpty,
          reason:
              'controller.dispose() repository.dispose() ni ham '
              'chaqirishi kerak',
        );

        async.elapse(const Duration(seconds: 5));

        expect(
          prefs.getInt(TasbihRepository.keyTotal),
          4321,
          reason: 'bekor qilingan taymer keyinroq ham yozmasligi kerak',
        );
      });
    });
  });
}
