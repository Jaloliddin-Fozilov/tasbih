import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/models/tasbih_snapshot.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('load()', () {
    test('bo\'sh storage — default qiymatlar, crash yo\'q', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();

      expect(repository.load(), TasbihSnapshot.initial);
    });

    test('2021-yilgi real ma\'lumot to\'g\'ri o\'qiladi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'isDarkToSave': true,
        'currentToSave': 12,
        'allToSave': 4321,
        'textCountToSave': 2,
        'textCountAllToSave': 12,
        // Eski, ishlatilmaydigan kalit — e'tiborsiz qoldirilishi kerak.
        'countToSave': 33,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      final TasbihSnapshot snapshot = repository.load();

      expect(snapshot.isDark, isTrue);
      expect(snapshot.current, 12);
      expect(snapshot.total, 4321);
      expect(snapshot.dhikrIndex, 2);
      expect(snapshot.cycleCount, 12);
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
    test('save() darhol yozmaydi, flush() yozadi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      repository.save(const TasbihSnapshot(
        isDark: true,
        current: 5,
        total: 42,
        dhikrIndex: 1,
        cycleCount: 5,
      ));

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
      expect(prefs.getInt(TasbihRepository.keyCycleCount), 5);
    });

    test('ketma-ket save\'lar bitta yozuvga birlashadi', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      for (int i = 1; i <= 10; i++) {
        repository.save(TasbihSnapshot.initial.copyWith(total: i));
      }
      await repository.flush();

      expect(
        prefs.getInt(TasbihRepository.keyTotal),
        10,
        reason: 'faqat oxirgi holat yozilishi kerak',
      );
    });

    test('kutilayotgan yozuv bo\'lmasa flush() zararsiz', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final TasbihRepository repository = await TasbihRepository.open();

      await repository.flush();
      await repository.flush();
    });

    test('disk kalitlari 2021-yilgi nomlarda qoladi', () {
      expect(TasbihRepository.keyIsDark, 'isDarkToSave');
      expect(TasbihRepository.keyCurrent, 'currentToSave');
      expect(TasbihRepository.keyTotal, 'allToSave');
      expect(TasbihRepository.keyDhikrIndex, 'textCountToSave');
      expect(TasbihRepository.keyCycleCount, 'textCountAllToSave');
    });
  });
}
