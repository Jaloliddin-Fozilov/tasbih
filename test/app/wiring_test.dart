import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/app.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/screens/dark_screen.dart';
import 'package:tasbih/screens/light_screen.dart';
import 'package:tasbih/state/tasbih_controller.dart';

/// `TasbihApp` <-> `TasbihController` <-> `TasbihRepository` **ulanishi**.
///
/// Uchala sinf alohida-alohida sinalgan (`test/state/`, `test/data/`), lekin
/// ularni bir-biriga bog'laydigan uchta joy — `initState` dagi observer,
/// `dispose` dagi `flush() -> dispose()` zanjiri va
/// `didChangeAppLifecycleState` — hech qanday test bilan qoplanmagan edi. Bu
/// fayl aynan shu ulanishni sinaydi, sinflarning ichki mantig'ini emas.
///
/// Eng qimmatlisi — ma'lumot yo'qolishi: foydalanuvchi bosadi, ilova fonga
/// o'tadi, hisob yo'qoladi. `TasbihRepository.dispose()` kutilayotgan yozuvni
/// **yozmasdan** bekor qiladi, shuning uchun tartib (`flush()` avval) va
/// hayot-sikl hook'i (Android'da jarayon ko'pincha `State.dispose()` umuman
/// ishlamasdan o'ldiriladi) yagona himoya.
///
/// **Fixture qoidasi: beshta maydon hech qachon bir xil qiymat tutmasin.**
///
/// `TasbihSnapshot` ning to'rtta `int` maydoni bir xil shaklda. Agar fixture
/// ichida ikkitasi teng qiymat tutsa, o'sha ikkalasini almashtirib yuborgan
/// xato hech qanday farq hosil qilmaydi va test uni ko'rmaydi. Shuning uchun
/// quyidagi fixture beshta har xil qiymat beradi va disk tekshirilganda
/// beshta kalitning **hammasi** nomi bilan tasdiqlanadi — xuddi shu qoida
/// `test/state/` va `test/data/` da ham qo'llanilgan.
const Map<String, Object> _stored = <String, Object>{
  'isDarkToSave': true,
  'currentToSave': 8,
  'allToSave': 4321,
  'textCountToSave': 1,
  'textCountAllToSave': 12,
};

/// Fixture'dagi umumiy hisob — bosishlardan oldingi qiymat.
const int _totalBeforeTaps = 4321;

/// Testlardagi bosishlar soni.
const int _tapCount = 3;

/// `_tapCount` ta bosishdan keyingi umumiy hisob.
///
/// Qorong'i ekranda bosish `incrementTotalOnly()` ni chaqiradi: faqat `total`
/// o'zgaradi, qolgan to'rtta maydon fixture'dagicha qoladi.
const int _totalAfterTaps = _totalBeforeTaps + _tapCount;

/// `flush()` va `dispose()` chaqiruvlarini **tartibi bilan** yozib boradigan
/// repository.
///
/// Diskning o'zi bu tartibni ko'rsata olmaydi: `TasbihRepository.dispose()`
/// taymerni bekor qiladi, lekin `_pending` ni tozalamaydi — ya'ni teskari
/// tartibda ham (`dispose()` avval) keyingi `flush()` qiymatni baribir yozib
/// yuboradi va disk to'g'ri ko'rinadi. Haqiqiy qurilmada esa `dispose()` dan
/// keyin flush umuman chaqirilmaydi. Shuning uchun tartib faqat chaqiruvlar
/// ro'yxati orqali tekshiriladi.
class _RecordingRepository extends TasbihRepository {
  _RecordingRepository(super.prefs);

  static const String flushStarted = 'flush boshlandi';
  static const String flushFinished = 'flush tugadi';
  static const String disposed = 'dispose';

  final List<String> calls = <String>[];

  @override
  Future<void> flush() async {
    calls.add(flushStarted);
    await super.flush();
    calls.add(flushFinished);
  }

  @override
  void dispose() {
    calls.add(disposed);
    super.dispose();
  }
}

void main() {
  /// Fixture'ni diskka joylaydi va o'sha do'kondagi `SharedPreferences` ni
  /// qaytaradi.
  ///
  /// Har bir test buni aynan bir marta chaqiradi: `setMockInitialValues()`
  /// har chaqirilganda butun do'konni almashtiradi, ikki marta chaqirilsa
  /// repository bir nusxaga yozib, tekshiruv boshqasini o'qib qolishi mumkin.
  Future<SharedPreferences> seedStore() async {
    SharedPreferences.setMockInitialValues(_stored);
    return SharedPreferences.getInstance();
  }

  /// Ilovani berilgan repository ustida quradi.
  ///
  /// `vibrate` ataylab almashtiriladi: standart implementatsiya `vibration`
  /// plugin'iga boradi va test muhitida `MissingPluginException` beradi.
  Future<void> pumpApp(WidgetTester tester, TasbihRepository repository) async {
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          vibrate: (int _) {},
        ),
      ),
    );
  }

  /// Hisoblagich yuzasini bosadi.
  ///
  /// Fixture ataylab `isDarkToSave: true` — qorong'i ekranning butun tanasi
  /// bitta `InkWell` (`incrementTotalOnly`), shuning uchun bosish uchun
  /// `Image.asset` yuklanishi shart emas. Yorug' ekranda tugma rasm bo'lgani
  /// uchun test rasmni oldindan keshga yuklashga majbur bo'lardi.
  Future<void> tapCounter(WidgetTester tester, {int times = _tapCount}) async {
    for (int i = 0; i < times; i++) {
      await tester.tapAt(tester.getCenter(find.byType(DarkScreen)));
      await tester.pump();
    }
  }

  /// Platformadan kelgan hayot-sikl xabarini simulyatsiya qiladi.
  ///
  /// `WidgetsBinding.handleAppLifecycleStateChanged` `@protected`, shuning
  /// uchun u to'g'ridan-to'g'ri chaqirilmaydi (analyzer
  /// `invalid_use_of_protected_member` berardi). Xabar haqiqiy ilovadagidek
  /// `flutter/lifecycle` kanali orqali yuboriladi — ya'ni yo'l ham real'roq.
  Future<void> sendLifecycleState(
    WidgetTester tester,
    AppLifecycleState state,
  ) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.lifecycle.name,
      const StringCodec().encodeMessage(state.toString()),
      null,
    );
    await tester.pump();
  }

  /// Daraxtni yechadi va `dispose()` zanjiridagi microtask'larni oqizadi.
  ///
  /// Har bir widget testi shu bilan tugaydi: aks holda `save()` ochgan
  /// debounce taymeri osilib qoladi va `flutter_test` "A Timer is still
  /// pending even after the widget tree was disposed" deb yiqiladi.
  Future<void> unmountApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  /// Diskdagi beshta kalitni bittalab tekshiradi.
  ///
  /// Faqat `allToSave` ni tekshirish maydonlar almashib ketganini ko'rmaydi,
  /// shuning uchun beshtasi ham nomi bilan tasdiqlanadi.
  void expectStoredTotal(SharedPreferences prefs, int total) {
    expect(
      prefs.getBool(TasbihRepository.keyIsDark),
      isTrue,
      reason: 'isDarkToSave',
    );
    expect(
      prefs.getInt(TasbihRepository.keyCurrent),
      8,
      reason: 'currentToSave',
    );
    expect(prefs.getInt(TasbihRepository.keyTotal), total, reason: 'allToSave');
    expect(
      prefs.getInt(TasbihRepository.keyDhikrIndex),
      1,
      reason: 'textCountToSave',
    );
    expect(
      prefs.getInt(TasbihRepository.keyCycleCount),
      12,
      reason: 'textCountAllToSave',
    );
  }

  /// Bosishdan keyin, lekin debounce oynasi tugamasdan oldin diskda hali eski
  /// qiymat turishi kerak.
  ///
  /// Bu tekshiruvsiz quyidagi testlar bo'sh bo'lardi: agar yozuv allaqachon
  /// tushib bo'lgan bo'lsa, `flush()` umuman chaqirilmasa ham disk to'g'ri
  /// ko'rinardi.
  void expectWriteStillPending(SharedPreferences prefs) {
    expect(
      prefs.getInt(TasbihRepository.keyTotal),
      _totalBeforeTaps,
      reason: 'debounce oynasi tugamaguncha disk eski qiymatda qolishi kerak',
    );
  }

  group('dispose zanjiri', () {
    testWidgets('daraxt yechilganda kutilayotgan bosishlar diskka tushadi', (
      WidgetTester tester,
    ) async {
      final SharedPreferences prefs = await seedStore();
      await pumpApp(tester, TasbihRepository(prefs));

      await tapCounter(tester);
      expectWriteStillPending(prefs);

      await unmountApp(tester);

      // `TasbihRepository.dispose()` kutilayotgan yozuvni yozmasdan bekor
      // qiladi. Agar `TasbihApp.dispose()` `flush()`siz faqat
      // `controller.dispose()` chaqirsa, bu uchta bosish jimgina yo'qoladi.
      expectStoredTotal(prefs, _totalAfterTaps);
    });

    testWidgets('flush() dispose() dan oldin va u tugagach chaqiriladi', (
      WidgetTester tester,
    ) async {
      final SharedPreferences prefs = await seedStore();
      final _RecordingRepository repository = _RecordingRepository(prefs);
      await pumpApp(tester, repository);

      await tapCounter(tester);
      expect(repository.calls, isEmpty, reason: 'hali hech narsa yechilmadi');

      await unmountApp(tester);

      expect(
        repository.calls,
        <String>[
          _RecordingRepository.flushStarted,
          _RecordingRepository.flushFinished,
          _RecordingRepository.disposed,
        ],
        reason:
            '`State.dispose()` sinxron, `await` qilib bo\'lmaydi — zanjir '
            '`whenComplete` bilan tuzilishi kerak, aks holda `dispose()` '
            'yozuv tugashini kutmaydi',
      );
      expectStoredTotal(prefs, _totalAfterTaps);
    });

    testWidgets('dispose() aynan bir marta chaqiriladi', (
      WidgetTester tester,
    ) async {
      final SharedPreferences prefs = await seedStore();
      final _RecordingRepository repository = _RecordingRepository(prefs);
      await pumpApp(tester, repository);

      await tapCounter(tester);
      await unmountApp(tester);

      // Ikkinchi `dispose()` `ValueNotifier` ichidan `FlutterError` tashlaydi,
      // shuning uchun "necha marta chaqirildi" emas, "aynan bir marta"
      // tekshiriladi — ikkinchi chaqiruv testni allaqachon yiqitgan bo'lardi.
      expect(
        repository.calls.where(
          (String call) => call == _RecordingRepository.disposed,
        ),
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('didChangeAppLifecycleState', () {
    // Android'da jarayon ko'pincha `State.dispose()` umuman ishlamasdan
    // o'ldiriladi. Foydalanuvchining hisobini amalda aynan shu hook himoya
    // qiladi, shuning uchun uchala holat ham alohida sinaladi.
    for (final AppLifecycleState state in <AppLifecycleState>[
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ]) {
      testWidgets('$state — kutilayotgan bosishlar diskka tushadi', (
        WidgetTester tester,
      ) async {
        final SharedPreferences prefs = await seedStore();
        await pumpApp(tester, TasbihRepository(prefs));

        await tapCounter(tester);
        expectWriteStillPending(prefs);

        await sendLifecycleState(tester, state);

        // Tekshiruv daraxt yechilishidan **oldin** — aks holda `dispose()`
        // dagi `flush()` natijani niqoblab, hook o'chirilgan bo'lsa ham test
        // yashil qolardi.
        expectStoredTotal(prefs, _totalAfterTaps);

        await unmountApp(tester);
      });
    }

    testWidgets('inactive — hali yozilmaydi', (WidgetTester tester) async {
      final SharedPreferences prefs = await seedStore();
      await pumpApp(tester, TasbihRepository(prefs));

      await tapCounter(tester);
      await sendLifecycleState(tester, AppLifecycleState.inactive);

      // Hook tanlangan holatlargagina javob berishi kerak, har qanday
      // hayot-sikl xabariga emas. Bu tekshiruvsiz yuqoridagi uchta test
      // `flush()` ni shartsiz chaqiradigan implementatsiyani ham qabul
      // qilardi.
      expectWriteStillPending(prefs);

      await unmountApp(tester);
    });

    testWidgets('daraxt yechilgach hook boshqa flush chaqirmaydi', (
      WidgetTester tester,
    ) async {
      final SharedPreferences prefs = await seedStore();
      final _RecordingRepository repository = _RecordingRepository(prefs);
      await pumpApp(tester, repository);

      await tapCounter(tester);
      await unmountApp(tester);
      final List<String> callsAtUnmount = List<String>.of(repository.calls);

      await sendLifecycleState(tester, AppLifecycleState.paused);

      // `initState` da qo'shilgan observer `dispose` da olib tashlanmasa, u
      // binding'da osilib qoladi va yechilgan `State` yechilgan controller
      // ustida ishlashda davom etadi.
      expect(
        repository.calls,
        callsAtUnmount,
        reason:
            'yechilgan daraxt hayot-sikl xabarini boshqa ko\'rmasligi '
            'kerak',
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('qayta qurish chegarasi', () {
    testWidgets('bosish MaterialApp ni qayta qurmaydi', (
      WidgetTester tester,
    ) async {
      final SharedPreferences prefs = await seedStore();
      await pumpApp(tester, TasbihRepository(prefs));
      final MaterialApp before = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );

      await tapCounter(tester, times: 1);

      // Bosish haqiqatan ishlagani — aks holda "qayta qurilmadi" degan
      // tekshiruv hech nima isbotlamasdi.
      expect(find.text('${_totalBeforeTaps + 1}'), findsOneWidget);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)),
        same(before),
        reason:
            '`MaterialApp` faqat `controller.isDark` ga obuna bo\'lishi '
            'kerak; `controller.state` ga obuna bo\'lsa har bosishda butun '
            'daraxt qayta quriladi',
      );

      await unmountApp(tester);
    });

    testWidgets('theme almashganda MaterialApp qayta quriladi', (
      WidgetTester tester,
    ) async {
      final SharedPreferences prefs = await seedStore();
      await pumpApp(tester, TasbihRepository(prefs));
      final MaterialApp before = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(find.byType(DarkScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.light_mode));
      await tester.pump();

      // Yuqoridagi test "MaterialApp hech qachon qayta qurilmaydi" degan
      // implementatsiyani ham qabul qilardi — bu yerda teskarisi qulflanadi.
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)),
        isNot(same(before)),
      );
      expect(find.byType(LightScreen), findsOneWidget);
      expect(find.byType(DarkScreen), findsNothing);

      await unmountApp(tester);
    });
  });
}
