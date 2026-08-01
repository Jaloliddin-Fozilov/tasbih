import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/models/dhikr.dart';
import 'package:tasbih/models/tasbih_snapshot.dart';
import 'package:tasbih/state/tasbih_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TasbihRepository repository;
  late TasbihController controller;
  late List<int> vibrations;

  Future<void> build({Map<String, Object> stored = const <String, Object>{}}) async {
    SharedPreferences.setMockInitialValues(stored);
    repository = await TasbihRepository.open();
    vibrations = <int>[];
    controller = TasbihController(
      repository: repository,
      initial: repository.load(),
      vibrate: vibrations.add,
    );
  }

  tearDown(() => controller.dispose());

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

    test('33-bosish keyingi zikrga o\'tadi va 33/33 hech qachon ko\'rinmaydi',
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
    });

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

    test('ikkinchi aylanada birinchi zikr 31 da to\'xtaydi (2021 off-by-one)',
        () async {
      await build();

      for (int i = 0; i < 131; i++) {
        controller.increment();
      }

      // 101–131-bosishlar current ni 1..31 qiladi, 32 emas: siklni
      // boshlagan cycleCount 0 emas, 1 edi. Bu ataylab saqlangan.
      expect(controller.snapshot.current, 31);
      expect(controller.snapshot.dhikrIndex, 0);
    });

    test('oxirgi zikr (count 1) bitta bosishda tugaydi', () async {
      await build(stored: <String, Object>{
        'textCountToSave': 3,
        'textCountAllToSave': 0,
        'currentToSave': 0,
        'allToSave': 99,
      });

      controller.increment();

      expect(controller.snapshot.dhikrIndex, 0);
      expect(controller.snapshot.total, 100);
      expect(vibrations, <int>[TasbihController.dhikrChangeVibrationMs]);
    });
  });

  group('incrementTotalOnly()', () {
    test('faqat total oshadi, boshqa hech narsa o\'zgarmaydi', () async {
      await build(stored: <String, Object>{
        'currentToSave': 5,
        'allToSave': 10,
        'textCountToSave': 2,
        'textCountAllToSave': 5,
      });

      controller.incrementTotalOnly();

      expect(controller.snapshot.total, 11);
      expect(controller.snapshot.current, 5);
      expect(controller.snapshot.dhikrIndex, 2);
      expect(controller.snapshot.cycleCount, 5);
      expect(vibrations, isEmpty);
    });
  });

  group('reset()', () {
    test('hamma hisoblagichni nollaydi va 500ms vibratsiya beradi', () async {
      await build(stored: <String, Object>{
        'currentToSave': 20,
        'allToSave': 500,
        'textCountToSave': 2,
        'textCountAllToSave': 20,
      });

      controller.reset();

      expect(controller.snapshot.current, 0);
      expect(controller.snapshot.total, 0);
      expect(controller.snapshot.dhikrIndex, 0);
      expect(controller.snapshot.cycleCount, 0);
      expect(vibrations, <int>[TasbihController.resetVibrationMs]);
    });

    test('theme tanlovini saqlaydi', () async {
      await build(stored: <String, Object>{'isDarkToSave': true});

      controller.reset();

      expect(controller.snapshot.isDark, isTrue);
    });
  });

  group('selectDhikr()', () {
    test('indeksni o\'rnatadi va current ni nollaydi', () async {
      await build(stored: <String, Object>{
        'currentToSave': 15,
        'textCountAllToSave': 15,
      });

      controller.selectDhikr(2);

      expect(controller.snapshot.dhikrIndex, 2);
      expect(controller.snapshot.current, 0);
      // 2021-yilgi selectText cycleCount ga tegmasdi.
      expect(controller.snapshot.cycleCount, 15);
    });

    test('chegaradan tashqari indeks e\'tiborsiz qoldiriladi', () async {
      await build();

      controller.selectDhikr(99);
      controller.selectDhikr(-1);

      expect(controller.snapshot.dhikrIndex, 0);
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
}
