# Release qadamlari

Bu modernizatsiya tugagan. Chiqarishdan oldin bitta qadam qoldi —
qurilmada tekshirish. versionCode hal qilindi (quyida).

## 1. versionCode — ✅ BAJARILDI

Play Console'dan aniqlandi (2026-08-03):

| Код версии | Название версии | Holat |
|---|---|---|
| **3** | **2.0.0** | Активно — 2022-09-03, 177 mamlakat |
| 2 | 2.0.0 | Неактивно |
| 1 | 1.0.0 | Неактивно |

`pubspec.yaml` endi:

    version: 2.1.0+4

`versionCode 4` — Play'dagi eng yuqori (3) dan bittaga katta.

`versionName 2.1.0` — minor bump, chunki foydalanuvchi uchun hech narsa
o'zgarmagan; butun ish ichki. Major bump (`3.0.0`) ko'rinishda yangilik
borligini anglatardi va noto'g'ri signal berardi.

> **Eslatma.** `pubspec.yaml` va `android/local.properties` ikkalasi ham
> `1.0.0` / `1` da qolib ketgan edi, garchi Play'da `2.0.0` / `3` turgan
> bo'lsa ham — demak 2022-yildagi build'lar `--build-name` va
> `--build-number` bilan qo'lda berilgan. Endi manba fayl haqiqatga mos.
>
> Agar reja bo'yicha `1.1.0+2` qo'yilganida, Play uni **rad etardi**
> (`versionCode 2 <= 3`), va nomi ham `2.0.0` dan orqaga ketardi.

## 2. Qurilmada tekshirish

Quyidagilar shu paytgacha HECH QACHON haqiqiy qurilmada
tekshirilmagan (bu mashinada Android emulyatori ishlamaydi va
lokal production build taqiqlangan):

- [ ] Ilova ochiladi va crash qilmaydi
- [ ] Tugma bosilganda hisob oshadi va tugma buriladi
- [ ] **Vibratsiya ishlaydi** — R8 `vibration` yoki `device_info_plus`
      plugin sinfini o'chirmaganini isbotlaydi
- [ ] Zikr dialogi ochiladi, tanlov ishlaydi
- [ ] Theme almashadi
- [ ] Ilovani butunlay yopib qayta oching → **hisob saqlangan**
      (SharedPreferences + R8 birga ishlayapti)
- [ ] **Edge-to-edge** — har ikki ekranda matn status bar yoki
      gesture bar ostiga kirmayaptimi, overflow chizig'i yo'qmi.
      Qurilmani burab ham ko'ring. Batafsil: reja Task 18 Step 5
      va quyidagi «Edge-to-edge» bo'limi.

Qurilma bo'lmasa — Play'ning **internal testing** trekiga yuklang,
production'ga emas.

---

# Avtomatik tekshiruvlar nimani ISBOTLAMAYDI

Branch yashil: `flutter analyze` 0 xato, 80 test o'tadi, coverage
96.7%, to'rtta golden bayt-ma-bayt o'zgarmagan.

Bularning hech biri quyidagilarni tekshirmaydi. Ro'yxat ataylab to'liq
yozilgan — bu loyihada "yashil belgi" ko'ringanidan kamroq maydonni
qamrab olishi bir necha marta aniqlangan. **Yashil degani "qurilmada
ishlaydi" degani emas.**

## R8 plugin sinflarini o'chirib yubormagani — tekshirilmagan

`android/app/proguard-rules.pro` da `vibration` va `device_info_plus`
uchun `-keep` qoidalari yozilgan. Ikkala plugin ham faqat platform
channel orqali chaqiriladi, ya'ni R8 Dart tomonidan ularga hech qanday
havola ko'rmaydi va qoida bo'lmasa ularni o'chirib yuborishi mumkin.

Bu qoidalar **hech qachon ishlatilib ko'rilmagan**. Ularni faqat R8
ishlaydigan release build tekshira oladi, u esa bu mashinada
qurilmagan.

Testlar bu bo'shliqni to'ldirmaydi: har bir test `TasbihController` ga
soxta `vibrate:` callback beradi (`test/state/tasbih_controller_test.dart`,
`test/widgets/interaction_test.dart`, `test/golden/screens_golden_test.dart`,
`test/app/wiring_test.dart`), shuning uchun haqiqiy
`Vibration.vibrate()` butun suite davomida **bir marta ham
chaqirilmaydi**.

Alomat, agar qoida ishlamasa: ilova ochiladi va hisob oshadi, lekin
vibratsiya yo'q — yoki zikr almashganda / reset bosilganda
`MissingPluginException` bilan crash bo'ladi.

## SharedPreferences jarayon qayta ishga tushganda saqlanishi — tekshirilmagan

Testlar `SharedPreferences.setMockInitialValues()` ishlatadi
(`test/app/main_test.dart`, `test/app/wiring_test.dart`) — bu xotiradagi
soxta do'kon. Haqiqiy `FlutterSharedPreferences.xml` yozilmaydi,
haqiqiy platform channel chaqirilmaydi, va **jarayonning o'lib qayta
ko'tarilishi** umuman simulyatsiya qilinmaydi.

Diskdagi kalitlar o'zgarmagani kod darajasida tasdiqlangan —
`lib/data/tasbih_repository.dart` da `isDarkToSave`, `currentToSave`,
`allToSave`, `textCountToSave`, `textCountAllToSave`, ya'ni 2021-yilgi
nomlar aynan saqlangan. Lekin mavjud foydalanuvchining telefonidagi
eski XML haqiqatan o'qilishini hech kim ko'rmagan, va R8 bilan birga
ishlashi ham sinalmagan.

## Edge-to-edge — golden testlar buni PRINTSIPIAL ravishda ushlay olmaydi

Bu ro'yxatdagi eng o'tkir xavf.

`targetSdk` endi **36** (Play talabi, majburiy edi). Android 15+ da
edge-to-edge majburiy, Android 16 da esa
`windowOptOutEdgeToEdgeEnforcement` butunlay e'tiborsiz qoldiriladi —
ya'ni undan **chiqish yo'li yo'q**. Ilova oynasi status bar va
navigatsiya paneli ortiga cho'ziladi.

Loyihadagi holat assimetrik:

* `lib/screens/light_screen.dart` — `body:` `SafeArea` bilan o'ralgan.
* `lib/screens/dark_screen.dart` — **`SafeArea` yo'q**, va u
  `SizedBox(height: MediaQuery.of(context).size.height)` ishlatadi.
  Edge-to-edge'da bu balandlik tizim panellari maydonini ham o'z ichiga
  oladi.

Flutter widget testlari Android tizim panellari insetlarini
simulyatsiya qilmaydi. `test/golden/golden_helper.dart` faqat
`physicalSize` va `devicePixelRatio` ni o'rnatadi; `viewPadding` va
`viewInsets` nol bo'lib qolaveradi. Shuning uchun:

> **To'rtala golden ham matn status bar ostiga kirib ketgan holatda
> ham, kirmagan holatda ham bir xil yashil bo'ladi.**

Golden baseline aynan shu regressiyaga nisbatan ko'r. Uni faqat
haqiqiy qurilma ko'rsatadi.

Agar qurilmada muammo ko'rinsa — bu haqiqiy regressiya, garchi barcha
testlar yashil bo'lsa ham. `DarkScreen` ga `SafeArea` qo'shish yechim
bo'lishi mumkin; u golden'larni o'zgartiradi, shuning uchun farqni
qo'lda ko'rib chiqib qayta baseline qilish kerak bo'ladi.

## Tugmaning burilishi va haqiqiy haptika — tekshirilmagan

Tugma har bosishda 15 gradusga buriladi (300 ms, linear). Test buni
`AnimatedRotation` ning `turns` qiymati bo'yicha tekshiradi
(`test/widgets/interaction_test.dart`) — ya'ni **hisoblangan qiymat**
to'g'riligi isbotlangan, haqiqiy ekranda silliq va tutilishsiz
chizilishi emas.

Vibratsiyaning haqiqiy uzunligi va kuchini
(`dhikrChangeVibrationMs = 350`, `resetVibrationMs = 500`) ham hech
narsa o'lchamagan.

## Golden'lar Play'dagi versiyaga mos kelishini ISBOTLAMAYDI

Buni alohida ta'kidlash kerak, chunki oson chalkashtiriladi.

To'rtta golden **refaktoring hech narsani o'zgartirmaganini**
isbotlaydi: ular Task 4 da, yangi arxitektura yozilishidan **oldin**
olingan va Task 14 da bayt-ma-bayt taqqoslangan.

Ular **Play'dagi APK bilan bir xil ko'rinishni** isbotlamaydi.
Baseline Flutter 3.44.8 da, Material 2 aniq qulflangan holda olingan
(`useMaterial3: false`, `lib/theme/app_theme.dart`); Play'dagi versiya
esa 2021-yilda Flutter 2.x bilan qurilgan. Ikki SDK orasidagi qoldiq
Material 2 chizish farqi — shrift metrikasi, ripple, elevation
tafsilotlari — **o'lchanmagan va eski toolchain'siz o'lchab
bo'lmaydi**.

Amaliy xulosa: agar internal testing'da ko'rinish 2021-yilgi
skrinshotlardan biroz farq qilsa, bu golden'lar o'tkazib yuborgan
regressiya emas, balki SDK drift'i bo'lishi mumkin. Ikkalasini faqat
qurilmada yonma-yon ko'rib ajratish mumkin.

---

# O'lchangan holat

Branch: `chore/modernization-2026`.

| Nima | Qiymat | Buyruq |
|---|---|---|
| Statik tahlil | `No issues found!` | `flutter analyze` |
| Testlar | 80 test, `All tests passed!` | `flutter test` |
| Coverage | **96.7%** (237/245 qator) | `flutter test --coverage` |
| Formatlash | 22 fayl, 0 o'zgargan | `dart format --output=none --set-exit-if-changed lib test` |
| `assets/` hajmi | **712 KB** (rasm 524 KB, shrift 188 KB) | `du -sh assets/` |
| Dekod qilingan rasm xotirasi | **13.21 MiB** (13,854,096 B) | Task 15 hisobi |
| Golden'lar | 4 ta, MD5 o'zgarmagan | `md5 test/golden/goldens/*.png` |

Golden MD5 (o'zgartirilmasin):

    e13c51c476b255adb985b1ea7d198f72  dark_screen.png
    27593712571ca2ded29c8732b842be97  dhikr_picker_dialog.png
    88e90beee46f70f4c51c17991eb7c49e  light_screen.png
    9a2f10fa8352d2d3a3db4f91ee220ca0  light_screen_long_dhikr.png

`flutter test --update-goldens` hech qachon ishlatilmasin — u
"UI o'zgarmadi" kafolatini jimgina yo'q qiladi.

## O'zgarmagan, ataylab

* `applicationId = "uz.iportal.tasbih01.tasbih"` — Play yangilanishni
  shu ID bo'yicha bog'laydi.
* SharedPreferences diskdagi kalitlari — mavjud foydalanuvchilar
  hisobi shularda yotibdi.
* Runtime bog'liqliklar: yangisi qo'shilmagan.

## O'zgargan

* `version:` — `1.0.0+1` → **`2.1.0+4`**. Play Console'dagi haqiqiy
  raqamlar bo'yicha: eng yuqori `versionCode` 3, `versionName` 2.0.0 edi.

## Merge holati

Branch `master` ga **merge qilinmagan**. Merge yoki PR qarorini
foydalanuvchi qabul qiladi.
