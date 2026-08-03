import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/app.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/state/tasbih_controller.dart';
import 'package:tasbih/widgets/tasbih_button.dart';

import '../golden/golden_helper.dart';

/// Foydalanuvchi haqiqatan bajaradigan harakatlar.
///
/// `test/state/` controller mantig'ini, `test/golden/` esa ko'rinishni
/// qulflaydi. Orada qolgan qatlam — **qaysi widget qaysi metodni chaqiradi** —
/// shu paytgacha ochiq edi: `TasbihButton` ni `incrementTotalOnly()` ga,
/// reset ikonkasini `toggleTheme()` ga ulab yuborsangiz na unit testlar, na
/// golden'lar buni sezardi.
///
/// Ikkita aniq bo'shliq shu fayl bilan yopiladi:
///
/// 1. **Yorug' ekrandagi tugma bosish.** `test/app/wiring_test.dart` ataylab
///    qorong'i ekranni bosadi (u yerda rasm kerak emas). Ilovaning eng oddiy
///    harakati — tasbih tugmasini bosib hisobning oshishi — hech qanday test
///    bilan qoplanmagan edi.
/// 2. **Burilish parametrlari.** Golden'lar faqat birinchi kadrni oladi, ya'ni
///    tugma har doim burchak 0 da suratga tushadi. 15 gradus, 300 ms va
///    `Curves.linear` ni bemalol o'zgartirib yuborish mumkin edi.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Reset testining tayanchi — beshta maydon ham **har xil** qiymatda.
  ///
  /// Loyihaning fixture qoidasi: ikki maydon teng qiymat tutsa, o'sha
  /// ikkalasining kalitini almashtirib yuborgan xato kuzatiladigan hech
  /// qanday farq hosil qilmaydi va test uni ko'rmaydi. Reja hujjatidagi
  /// variantda `currentToSave` ham, `textCountAllToSave` ham 12 edi;
  /// bu yerda ikkinchisi ajratilgan.
  const Map<String, Object> resetFixture = <String, Object>{
    'isDarkToSave': false,
    'currentToSave': 12,
    'allToSave': 500,
    'textCountToSave': 1,
    'textCountAllToSave': 27,
  };

  /// Ilovani berilgan disk holati ustida quradi.
  ///
  /// 🔴 `precacheAppImages()` **majburiy**. `flutter test` da asset rasmi
  /// dekod qilinishi haqiqiy async ish talab qiladi, `pump()` esa uni hech
  /// qachon tugatmaydi. Rasmsiz `Image.asset(width: 250)` balandligi 0 bo'lib
  /// qoladi (`RenderImage` rasm yo'qda `constraints.smallest` ni oladi), ya'ni
  /// `TasbihButton` nol balandlikdagi quti bo'ladi va
  /// `tester.tap(find.byType(TasbihButton))` hech nimaga tegmaydi — test
  /// jimgina "0 ta bosish" ni tekshirib qolaveradi.
  ///
  /// Bundan ham yomoni: `ImageCache` global va testlar orasida tozalanmaydi,
  /// shuning uchun oldingi testlar keshni isitib qo'ysa bosish **ba'zan**
  /// ishlaydi. Precache'siz burilish testi butun fayl ishga tushganda o'tadi,
  /// yolg'iz ishga tushganda yiqiladi. Bu yerdagi precache aynan shu tartibga
  /// bog'liqlikni yo'q qiladi.
  Future<void> pumpApp(
    WidgetTester tester, {
    Map<String, Object> stored = const <String, Object>{},
  }) async {
    SharedPreferences.setMockInitialValues(stored);
    await precacheAppImages(tester);
    final TasbihRepository repository = await TasbihRepository.open();
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          // Standart implementatsiya `vibration` plugin'iga boradi va test
          // muhitida `MissingPluginException` beradi.
          vibrate: (int _) {},
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('tugma bosilganda hisoblagich oshadi', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('0/33'), findsOneWidget);

    await tester.tap(find.byType(TasbihButton));
    await tester.pump();

    expect(find.text('1/33'), findsOneWidget);
    expect(find.text('Жами: 1'), findsOneWidget);
  });

  testWidgets('oy ikonkasi qorong\'i ekranga o\'tkazadi', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    expect(find.byIcon(Icons.dark_mode), findsOneWidget);

    await tester.tap(find.byIcon(Icons.dark_mode));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.light_mode), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode), findsNothing);
  });

  testWidgets('qorong\'i ekranda bosish faqat umumiy hisobni oshiradi', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      stored: <String, Object>{'isDarkToSave': true, 'allToSave': 40},
    );

    expect(find.text('40'), findsOneWidget);

    // DarkScreen'dagi yagona InkWell — butun body'ni qoplaydigan bosish
    // maydoni. AppBar'dagi IconButton'lar InkWell emas, InkResponse
    // ishlatadi, shuning uchun bu topilma noaniq emas.
    await tester.tap(find.byType(InkWell));
    await tester.pump();

    expect(find.text('41'), findsOneWidget);

    // "**faqat** umumiy hisob" qismini isbotlash uchun yorug' ekranga
    // qaytamiz: qorong'i ekran `current` ni umuman ko'rsatmaydi, shuning
    // uchun faqat `41` ni tekshiradigan test `incrementTotalOnly()` o'rniga
    // `increment()` ulab yuborilganini sezmasdi — u ham `total` ni bittaga
    // oshiradi va qorong'i ekranda natija bir xil ko'rinadi.
    await tester.tap(find.byIcon(Icons.light_mode));
    await tester.pumpAndSettle();

    expect(find.text('0/33'), findsOneWidget);
    expect(find.text('Жами: 41'), findsOneWidget);
  });

  testWidgets(
    'zikr matnini bosish dialogni ochadi va tanlov matnni o\'zgartiradi',
    (WidgetTester tester) async {
      await pumpApp(tester);

      expect(find.text('Субҳааналлоҳ'), findsOneWidget);

      await tester.tap(find.text('Субҳааналлоҳ'));
      await tester.pumpAndSettle();

      expect(find.text('YOPISH'), findsOneWidget);
      expect(find.text('Аллоҳу Акбар'), findsOneWidget);

      await tester.tap(find.text('Аллоҳу Акбар'));
      await tester.pumpAndSettle();

      expect(find.text('YOPISH'), findsNothing);
      expect(find.text('Аллоҳу Акбар'), findsOneWidget);
      expect(find.text('Субҳааналлоҳ'), findsNothing);
    },
  );

  testWidgets('YOPISH dialogni tanlovsiz yopadi', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Субҳааналлоҳ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('YOPISH'));
    await tester.pumpAndSettle();

    expect(find.text('YOPISH'), findsNothing);
    expect(find.text('Субҳааналлоҳ'), findsOneWidget);
  });

  testWidgets('tugma har bosishda 15 gradusga buriladi (300ms, linear)', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    AnimatedRotation rotation() =>
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation));

    // Golden testlar faqat birinchi kadrni oladi, ya'ni tugma har doim
    // burchak 0 da suratga tushadi. Aylanish parametrlarini FAQAT shu test
    // himoya qiladi — ularsiz 15 gradusni 30 ga o'zgartirib yuborish
    // sezilmay qoladi.
    //
    // Kutilgan qiymatlar ataylab qo'lda yozilgan: `_degreesPerTap` yoki
    // `_rotationDuration` dan hisoblangan test o'sha konstantalarning
    // o'zgarganini hech qachon ko'rmaydi.
    expect(rotation().turns, 0.0);
    expect(rotation().duration, const Duration(milliseconds: 300));
    // `TasbihButton` `curve` bermaydi — `ImplicitlyAnimatedWidget` standarti
    // `Curves.linear`, va 2021-yilgi `rotation.dart` ham shunday edi. Bu
    // tekshiruv keyinchalik kimdir aniq `curve` qo'shib qo'yishini ushlaydi.
    expect(rotation().curve, Curves.linear);

    await tester.tap(find.byType(TasbihButton));
    await tester.pump();

    expect(rotation().turns, closeTo(15 / 360, 1e-9));

    await tester.tap(find.byType(TasbihButton));
    await tester.pump();

    expect(rotation().turns, closeTo(30 / 360, 1e-9));
  });

  testWidgets('reset ikonkasi hisoblagichlarni nollaydi', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, stored: resetFixture);

    expect(find.text('12/33'), findsOneWidget);
    expect(find.text('Жами: 500'), findsOneWidget);
    // `textCountToSave: 1` ekranda ko'rinsin — aks holda reset'dan keyingi
    // "Субҳааналлоҳ" tekshiruvi indeks allaqachon 0 bo'lgan holatda ham
    // yashil bo'lardi.
    expect(find.text('Алҳамдулиллааҳ'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.restart_alt));
    await tester.pump();

    expect(find.text('0/33'), findsOneWidget);
    expect(find.text('Жами: 0'), findsOneWidget);
    expect(find.text('Субҳааналлоҳ'), findsOneWidget);
    // Reset theme tanlovini saqlaydi — yorug' ekranda qolamiz.
    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
  });
}
