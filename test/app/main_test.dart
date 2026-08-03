import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/app.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/main.dart' as entrypoint;
import 'package:tasbih/models/tasbih_snapshot.dart';
import 'package:tasbih/screens/dark_screen.dart';
import 'package:tasbih/screens/light_screen.dart';
import 'package:tasbih/state/tasbih_controller.dart';
import 'package:tasbih/widgets/tasbih_button.dart';

import '../golden/golden_helper.dart';

/// Ilovaning haqiqiy kirish nuqtasi — `lib/main.dart` dagi `main()`.
///
/// Nega alohida fayl kerak bo'ldi: `test/app/wiring_test.dart` `TasbihApp` ni
/// **o'zi** quradi — controller'ni ham, `initial` snapshot'ni ham test yozadi.
/// Shu sababli `lib/main.dart` ni bironta test import qilmasdi va u
/// `coverage/lcov.info` da umuman ko'rinmasdi. Ayni o'sha o'lchanmagan
/// beshta qatorda ilovaning eng qimmat qatori turibdi:
///
/// ```dart
/// final TasbihSnapshot initial = repository.load();
/// ```
///
/// Uni `TasbihSnapshot.initial` ga almashtiring — Play Store'dagi har bir
/// foydalanuvchi har ochilishda yillar davomida yig'ilgan hisobini yo'qotadi,
/// 77 ta test esa hammasi yashil qolaveradi. Bu fayl aynan shu mutatsiyani
/// o'ldiradi: `main()` chaqiriladi va ekranga **diskdagi** qiymatlar
/// chiqqani tekshiriladi.
///
/// **Fixture qoidasi: beshta maydon hech qachon bir xil qiymat tutmasin.**
/// `TasbihSnapshot` ning to'rtta `int` maydoni bir xil shaklda — fixture'da
/// ikkitasi teng bo'lsa, o'sha ikkalasining kalitini almashtirib yuborgan
/// xato hech qanday farq hosil qilmaydi. Qiymatlar bundan tashqari
/// standart holatdan (`TasbihSnapshot.initial` — beshtasi ham 0/false)
/// **uzoq** tanlangan: standart holat ularning bironasini tasodifan hosil
/// qila olmaydi.
const Map<String, Object> _lightStore = <String, Object>{
  'isDarkToSave': false,
  'currentToSave': 17,
  'allToSave': 4096,
  'textCountToSave': 2,
  'textCountAllToSave': 29,
};

/// `_lightStore` diskdan to'g'ri o'qilganda hosil bo'ladigan holat.
const TasbihSnapshot _lightSnapshot = TasbihSnapshot(
  isDark: false,
  current: 17,
  total: 4096,
  dhikrIndex: 2,
  cycleCount: 29,
);

/// Qorong'i bayroq uchun alohida fixture.
///
/// `isDark` ning standart qiymati `false`, shuning uchun yorug' fixture
/// "diskdan o'qildi" ni va "standart qiymatga tushdi" ni farqlay olmaydi.
/// Faqat `true` bilan yuklangan ikkinchi test bu maydonni qulflaydi.
const Map<String, Object> _darkStore = <String, Object>{
  'isDarkToSave': true,
  'currentToSave': 5,
  'allToSave': 8123,
  'textCountToSave': 3,
  'textCountAllToSave': 61,
};

const TasbihSnapshot _darkSnapshot = TasbihSnapshot(
  isDark: true,
  current: 5,
  total: 8123,
  dhikrIndex: 3,
  cycleCount: 61,
);

/// Bitta bosishdan keyingi kutilgan disk holati (`_lightStore` ustida).
///
/// `cycleCount: 29` zikrning `count - 1 = 32` sidan kichik, shuning uchun
/// `TasbihController.increment()` ning birinchi shoxi ishlaydi: `current`
/// va `total` bittaga oshadi, `cycleCount` bittaga oshadi, `dhikrIndex`
/// o'zgarmaydi.
///
/// 🔴 Fixture ataylab shu shoxda qoladi: `main()` haqiqiy `vibrate`
/// implementatsiyasini ulaydi (test uni almashtira olmaydi), zikr almashadigan
/// shox esa `Vibration.vibrate` ni chaqiradi va test muhitida
/// `MissingPluginException` beradi.
const int _currentAfterTap = 18;
const int _totalAfterTap = 4097;
const int _cycleCountAfterTap = 30;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Shriftlarsiz matn fallback bilan chiziladi va `Icons.*` o'rniga bo'sh
  // to'rtburchak chiqadi. Finder'lar baribir ishlaydi, lekin layout haqiqiy
  // ilovadagidan farq qiladi — bu fayl esa ilovani aynan `main()` orqali
  // ko'targani uchun muhit ham iloji boricha haqiqiyroq bo'lgani ma'qul.
  setUpAll(loadGoldenFonts);

  /// Diskni to'ldiradi va ilovani **haqiqiy** `main()` orqali ko'taradi.
  ///
  /// 🔴 `precacheAppImages()` majburiy. `flutter test` da asset rasmini dekod
  /// qilish haqiqiy async ish talab qiladi, `pump()` esa uni hech qachon
  /// tugatmaydi. Rasmsiz `Image.asset(width: 250)` balandligi 0 bo'lib qoladi
  /// (`RenderImage` rasm yo'qda `constraints.smallest` ni oladi), ya'ni
  /// `TasbihButton` nol balandlikdagi quti bo'ladi va bosish hech nimaga
  /// tegmaydi. Tekshirilgan: precache olib tashlansa uchinchi test — yolg'iz
  /// ham, butun fayl bilan ham — `18/33` topa olmay yiqiladi.
  ///
  /// `ImageCache` global va testlar orasida tozalanmaydi, shuning uchun
  /// precache **har bir** testda chaqiriladi. Uni faqat bitta testda qoldirish
  /// qolganlarini "oldingi test keshni isitib qo'ygani uchun" o'tadigan, lekin
  /// yolg'iz ishga tushirilganda yiqiladigan holatga solib qo'yadi.
  Future<void> runMain(WidgetTester tester, Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    await precacheAppImages(tester);

    await entrypoint.main();

    // `main()` ichidagi `runApp()` ishlab chiqarishda ildizni `Timer.run`
    // orqali biriktiradi (`WidgetsBinding.scheduleAttachRootWidget`), lekin
    // `AutomatedTestWidgetsFlutterBinding` uni override qilib **sinxron**
    // bajaradi va warm-up kadrini ham joyida chizadi. Ya'ni daraxt
    // `await main()` qaytganda allaqachon qurilgan bo'ladi va bu kadr
    // finder'lar ishlashi uchun shart emas — tekshirilgan, usiz ham uchala
    // test o'tadi. U shunchaki testni binding'ning ichki tafsilotiga bog'lab
    // qo'ymaslik uchun turadi.
    await tester.pump(Duration.zero);
  }

  /// `main()` daraxtga bergan controller.
  ///
  /// `cycleCount` ning ekranda pikseli yo'q, shuning uchun uni faqat shu
  /// yerdan tekshirish mumkin. Butun snapshot bir marta solishtiriladi:
  /// `TasbihSnapshot` da `==` va `toString()` bor, ya'ni yiqilganda xabar
  /// beshta maydonning qaysi biri farq qilganini ko'rsatadi.
  TasbihController controllerOf(WidgetTester tester) =>
      tester.widget<TasbihApp>(find.byType(TasbihApp)).controller;

  testWidgets('main() yorug\' ekranni diskdagi qiymatlar bilan ko\'taradi', (
    WidgetTester tester,
  ) async {
    await runMain(tester, _lightStore);

    expect(find.byType(LightScreen), findsOneWidget);
    expect(find.byType(DarkScreen), findsNothing);

    // Foydalanuvchi ko'radigan uchta qiymat. Uchalasi ham standart holatda
    // boshqacha bo'ladi (`0/33`, `Жами: 0`, `Субҳааналлоҳ`), shuning uchun
    // `repository.load()` ni `TasbihSnapshot.initial` ga almashtirgan
    // mutatsiya shu yerda yiqiladi.
    expect(find.text('17/33'), findsOneWidget);
    expect(find.text('Жами: 4096'), findsOneWidget);
    expect(find.text('Аллоҳу Акбар'), findsOneWidget);

    // Standart indeks 0 ning matni ekranda **bo'lmasligi** kerak — busiz
    // yuqoridagi tekshiruv indeks 0 ga tushib qolganini ko'rmasligi mumkin
    // edi (ikkala zikrning ham `count` i 33).
    expect(find.text('Субҳааналлоҳ'), findsNothing);

    expect(controllerOf(tester).snapshot, _lightSnapshot);
  });

  testWidgets('main() qorong\'i bayroqni diskdan ko\'taradi', (
    WidgetTester tester,
  ) async {
    await runMain(tester, _darkStore);

    expect(find.byType(DarkScreen), findsOneWidget);
    expect(find.byType(LightScreen), findsNothing);
    expect(find.text('8123'), findsOneWidget);

    expect(controllerOf(tester).snapshot, _darkSnapshot);
  });

  testWidgets('main() qurgan ilova bosishni o\'sha do\'konga yozadi', (
    WidgetTester tester,
  ) async {
    await runMain(tester, _lightStore);

    // `main()` ochgan `SharedPreferences` bilan **bir xil** nusxa:
    // `setMockInitialValues()` static nusxani tozalaydi, undan keyingi har
    // bir `getInstance()` esa o'sha bitta obyektni qaytaradi.
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await tester.tap(find.byType(TasbihButton));
    await tester.pump();

    expect(find.text('$_currentAfterTap/33'), findsOneWidget);

    // Debounce oynasi tugamaguncha diskda eski qiymat turishi kerak. Bu
    // tekshiruvsiz quyidagi assert'lar bo'sh bo'lardi: yozuv allaqachon
    // tushib bo'lgan bo'lsa, `dispose()` zanjiri umuman ishlamasa ham disk
    // to'g'ri ko'rinardi.
    expect(
      prefs.getInt(TasbihRepository.keyTotal),
      _lightStore['allToSave'],
      reason: 'debounce oynasi tugamaguncha disk eski qiymatda qolishi kerak',
    );

    // Daraxtni yechish `TasbihApp.dispose()` dagi `flush() -> dispose()`
    // zanjirini ishga tushiradi. Busiz kutilayotgan debounce taymeri osilib
    // qoladi va `flutter_test` "A Timer is still pending even after the
    // widget tree was disposed" deb yiqiladi.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    // Beshta kalit ham nomi bilan tekshiriladi: faqat `allToSave` ni
    // tekshirgan test maydonlar almashib ketganini ko'rmaydi.
    expect(
      prefs.getBool(TasbihRepository.keyIsDark),
      isFalse,
      reason: 'isDarkToSave',
    );
    expect(
      prefs.getInt(TasbihRepository.keyCurrent),
      _currentAfterTap,
      reason: 'currentToSave',
    );
    expect(
      prefs.getInt(TasbihRepository.keyTotal),
      _totalAfterTap,
      reason: 'allToSave',
    );
    expect(
      prefs.getInt(TasbihRepository.keyDhikrIndex),
      _lightStore['textCountToSave'],
      reason: 'textCountToSave — bosish zikrni almashtirmasligi kerak',
    );
    expect(
      prefs.getInt(TasbihRepository.keyCycleCount),
      _cycleCountAfterTap,
      reason: 'textCountAllToSave',
    );
  });
}
