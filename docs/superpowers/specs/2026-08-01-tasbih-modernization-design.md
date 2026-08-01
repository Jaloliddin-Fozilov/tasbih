# Tasbih — Modernizatsiya Design Spec

**Sana:** 2026-08-01
**Loyiha:** `uz.iportal.tasbih01.tasbih`
**Holat:** Tasdiqlangan (design)

---

## 1. Kontekst va maqsad

Tasbih — 2021-yil oktyabrda yaratilgan, 2022-yil iyulda oxirgi marta tegilgan Flutter ilovasi.
Google Play'da chop etilgan va real foydalanuvchilari bor. Kod bazasi Flutter 2.x / Dart 2.12
davriga tegishli va hozirgi Flutter SDK'da **umuman kompilyatsiya bo'lmaydi**.

**Maqsad:** ilovani ishlaydigan, tez va Play Store talablariga javob beradigan holatga keltirish —
foydalanuvchi ko'radigan hech narsani o'zgartirmasdan.

**Muvaffaqiyat mezonlari:**

| Mezon | Hozir | Maqsad |
|---|---|---|
| `flutter analyze` | 3 error, 1 warning, 6 info | **0 issue** |
| Rasm xotirasi | ~91 MiB | **< 15 MiB** → ✅ **13.9 MB** o'lchandi |
| Rasm assetlari (fayl hajmi) | 4.7 MB | ~~< 400 KB~~ → **522 KB** (quyidagi izohga qarang) |

> **Fayl hajmi maqsadiga ataylab yetilmadi.** 400 KB rejalashtirilgan edi, natija 522 KB. Ortiqcha 130 KB butunlay `image.webp` — mandala **lossless** saqlandi, chunki oltin gradient lossy siqishda banding beradi va u ilovaning eng ko'zga tashlanadigan elementi. Fon esa lossy q88 da — 3 904 ta tekis blokda o'lchandi, banding yo'q (blok std 0.031 → 0.032).
>
> Asosiy maqsad — **xotira** — bajarildi: 95.3 MB → 13.9 MB, ya'ni `ImageCache` byudjetining 90.9% i o'rniga 13.2% i.
| Font (subset — shartli, 6.1) | 784 KB | **< 400 KB yoki o'zgarmaydi** |
| Disk yozuvi (1 bosish) | 4× | **1×, debounced** |
| `build()` da I/O | Bor (cheksiz loop) | **Yo'q** |
| targetSdk | 30 (Play qabul qilmaydi) | **36** |
| Test coverage | 0% (test soxta) | **≥ 80%** |
| UI ko'rinishi | — | **golden baseline'ga nisbatan piksel-ma-piksel o'zgarmagan** (quyidagi izohga qarang) |

> **"O'zgarmagan" nimaga nisbatan.** Golden baseline (8.1-bo'lim) Material 2 ni **Flutter 3.44.8 renderi bilan** yozib oladi. Play Store'dagi binar esa 2021-yilgi Flutter 2.x bilan qurilgan. Ikki SDK orasida Material 2 renderida qoldiq farq bo'lishi mumkin va uni eski toolchain'siz o'lchab bo'lmaydi.
>
> Ya'ni testlar isbotlaydigan narsa: **refactor ko'rinishni o'zgartirmadi**. Ular isbotlamaydigan narsa: natija Play'dagi ilova bilan pikselgacha bir xil. `useMaterial3: false` bu farqni minimallashtiradi (M3 default'i AppBar uslubi, elevation va typography'ni sezilarli o'zgartirar edi), lekin nolga tushirmaydi. Bu farqni baholashning yagona yo'li — yangi build'ni qurilmada eski o'rnatilgan versiya bilan yonma-yon solishtirish.

---

## 2. Cheklovlar (muzokara qilinmaydi)

Bular foydalanuvchi tomonidan tasdiqlangan va buzilishi mumkin emas:

1. **UI o'zgarmaydi.** Ranglar, joylashuv, shriftlar, animatsiyalar, hisoblash xatti-harakati —
   hammasi aynan hozirgidek. Faqat ichki muhandislik ishi.
2. **`applicationId = "uz.iportal.tasbih01.tasbih"` o'zgarmaydi.** Aks holda Play Store buni
   yangilanish emas, alohida ilova deb qabul qiladi va mavjud foydalanuvchilar uzilib qoladi.
3. **SharedPreferences kalitlari o'zgarmaydi.** Foydalanuvchining hisoblagichi yo'qolmasligi shart.
4. **Faqat Android.** `ios/`, `web/`, `macos/`, `windows/`, `linux/` papkalari o'chiriladi.
5. **Yangi runtime dependency qo'shilmaydi.** Holat boshqaruvi Flutter'ning o'z vositalari bilan.
6. **Lokal production build yo'q** (loyiha qoidasi). `flutter build` faqat CI'da. Lokalda
   `flutter run`, `flutter test`, `flutter analyze` ishlatiladi.

---

## 3. Hozirgi holat auditi

### 3.1 Kompilyatsiya xatolari (ilova ishga tushmaydi)

| Xato | Joy | Sabab |
|---|---|---|
| `The named parameter 'bodyText2' isn't defined` | `lib/main.dart:234` | Flutter 3.x da `TextTheme` Material 3 nomlariga o'tgan |
| `Target of URI doesn't exist: 'package:vibration_web/...'` | `lib/generated_plugin_registrant.dart:10` | 2021-yildan qolgan generated web artefakti, `lib/` ichida commit qilingan |
| `Undefined name 'VibrationWebPlugin'` | `lib/generated_plugin_registrant.dart:17` | ⤴ shu bilan bir xil |

### 3.2 Kritik runtime muammolari

**Cheksiz rebuild loop** — `lib/main.dart:225`

```dart
Widget build(BuildContext context) {
  getValues();          // async, ichida setState() chaqiradi
  return MaterialApp(...);
}
```

`build()` → `getValues()` → `await` → `setState()` → `build()` → … Ilova har frame'da diskdan
o'qiydi va butun widget daraxtini qayta quradi. Bu "sekinlik" va batareya sarfining asosiy sababi.

**Holat Widget ichida saqlangan** — `lib/main.dart:12-18`

```dart
class MyApp extends StatefulWidget {
  bool isDark = false;   // mutable field, StatefulWidget ichida
  int current = 0;
  // ...
}
```

Analyzer buni `must_be_immutable` warning bilan ushlaydi. Widget'lar immutable bo'lishi shart;
Flutter ularni qayta yaratganda bu qiymatlar yo'qoladi.

**Birinchi ochilishda crash** — `lib/main.dart:45-50`

```dart
widget.isDark = prefs.getBool('isDarkToSave')!;   // null assertion
```

Yangi o'rnatgan foydalanuvchida kalitlar yo'q → `null` → `!` crash qiladi. `getValues()` async
bo'lgani uchun xato "yutilib" ketadi, lekin holat hech qachon yuklanmaydi.

**RangeError xavfi** — `lib/main.dart:104`

`mapList[widget.textCount]` chegara tekshiruvisiz. `textCountToSave` buzilgan bo'lsa (masalan 7),
ilova crash qiladi.

**Ortiqcha disk yozuvi** — `lib/main.dart:101-150`

`changerPlus()` da `saveValues()` ning **4 ta chaqiruv joyi** bor: uchtasi bir-birini istisno
qiluvchi shoxchalarda, bittasi shartsiz dumda. Ya'ni bitta bosishda **2 tasi** bajariladi
(bitta shoxcha + dum), har biri 5 ta `prefs.setInt()` → **10 ta platform channel chaqiruvi**
bitta bosishda. Yangi kodda bu bitta debounce'li yozuvga tushadi.

> Dastlab bu yerda "4 marta / 20 chaqiruv" deb yozilgan edi — chaqiruv joylari sanalgan,
> bajarilishi emas. Task 9 review'i mutatsion tekshiruv paytida buni topdi va tuzatdi.

**`setState` ichida async I/O** — `lib/main.dart:156-158`, va `setState` ichida
`Vibration.vibrate()` side effect — `lib/main.dart:97`, `117`, `127`.

### 3.3 Nomlanish chalkashligi

`lib/main.dart:246-255` da `FirstTheme` ga 8 ta positional argument uzatiladi:

```dart
FirstTheme(changeTheme, mapList, widget.textCount, widget.current,
           restart, changerPlus, widget.all, selectText)
//                               ^^^^^^^^^^ 7-argument
```

`lib/screens/first_theme.dart:15` da 7-parametr nomi `textCountAll`, lekin unga
**`widget.all`** (umumiy jami) uzatilmoqda. Ayni paytda `_MyAppState.textCountAll` butunlay
boshqa qiymat — joriy zikr sikli ichidagi hisob. Ikki xil ma'no, bir xil nom.

Hozir tasodifan to'g'ri ishlaydi, chunki `All(all: textCountAll)` ga aynan umumiy jami kerak edi.
Lekin 4 ta `int` parametr orasida birortasining o'rnini almashtirish kompilyator ushlamaydigan
va sezilmaydigan bug beradi.

### 3.4 Assetlar

| Fayl | Fayl hajmi | O'lcham | Dekod qilinganda (RGBA) | Ekranda |
|---|---|---|---|---|
| `background.png` | 3.24 MB | 3543 × 4961 | **67 MiB** | to'liq ekran, `BoxFit.cover` |
| `image.png` | 1.48 MB | 2500 × 2500 | **24 MiB** | 250 logical px |
| `Andika-Regular.ttf` | 784 KB | — | — | subset qilinmagan |

Flutter `ImageCache` standart limiti — **100 MiB**. Bu ikki rasm 91 MiB egallaydi, ya'ni kesh
deyarli to'la. `image.png` ekranda 250 logical px (3× DPI da 750 fizik piksel) chiziladi, lekin
2500 px dekod qilinadi — **10× ortiqcha**.

Rasm turlari (siqish strategiyasi uchun muhim):
- `background.png` — to'q ko'k tekis fon + nozik islimiy naqsh. **Alpha yo'q.** Vektor uslubidagi grafika.
- `image.png` — oltin mandala, **alpha kanali bor**, oltin gradient (banding xavfi).

### 3.5 Android toolchain

| Komponent | Hozir | Muammo |
|---|---|---|
| Gradle | 6.7 | JDK 17 bilan ishlamaydi |
| AGP | 4.1.0 | Flutter'ning yangi Gradle plugin'i bilan mos emas |
| Kotlin | 1.5.0 | Juda eski |
| Java | 8 | Flutter 17 talab qiladi |
| compileSdk | 31 | 36 kerak |
| targetSdk | 30 | **Play Store 35+ talab qiladi — yuklab bo'lmaydi** |
| minSdk | 16 | Flutter minimum 24 |
| Gradle DSL | Groovy, `apply plugin:` | Yangi Flutter `plugins {}` DSL kutadi |
| `android.enableJetifier` | `true` | Keraksiz; har dependency bytecode'ini qayta yozadi, build'ni sekinlashtiradi |

**Manifest muammolari** (`android/app/src/main/AndroidManifest.xml`):
- `android:exported` yo'q → targetSdk 31+ da **build error**
- `android:name="${applicationName}"` yo'q
- `<queries>` (PROCESS_TEXT) bloki yo'q
- `SplashScreenDrawable` meta-data — deprecated
- `package="uz.iportal.tasbih01.tasbih"` — AGP 8 da olib tashlangan, `namespace` ga ko'chishi kerak

**Signing:**
- `android/app/key.jks` va `android/key.properties` mavjud, `.gitignore` da, hech qachon commit
  qilinmagan. Keystore o'qildi va soz: PKCS12, `key0` entry, SHA-256
  `55:1A:AB:CA:6B:FC:1A:33:02:8C:39:50:3B:5F:7A:E3:D3:AF:1B:47:30:32:BA:DB:CB:CC:1C:3E:6C:53:EB:03`
- **Xato:** `storeFile=/home/jaloliddin/flutter_projects/tasbih/android/app/key.jks` — Linux yo'li,
  hozirgi macOS mashinasida mavjud emas. Release build shu yerda yiqiladi.

`MainActivity.kt` bo'yicha: git'da `uz/iportal/tasbih/MainActivity.kt` o'chirilgan holatda staged,
lekin haqiqiy fayl `uz/iportal/tasbih01/tasbih/MainActivity.kt` da mavjud va `applicationId` ga mos.
Bu **to'g'ri tozalash**, muammo emas.

### 3.6 Paketlar

| Paket | Hozir | Maqsad | Izoh |
|---|---|---|---|
| `shared_preferences` | 2.0.15 | **^2.5.5** | tasdiqlangan |
| `vibration` | 1.7.7 (`dev_dependencies` da!) | **^3.2.0** (`dependencies` ga) | tasdiqlangan: minSdk 21, `namespace` bor |
| `flutter_lints` | ^1.0.0 | **^6.0.0** | |
| `cupertino_icons` | ^1.0.2 | **^1.0.9** | |
| `animated_rotation` | ^2.0.0 (`dev_dependencies` da) | **o'chiriladi** | kodda umuman ishlatilmaydi |
| `environment.sdk` | `>=2.12.0 <3.0.0` | stable Dart versiyasiga mos | Dart 3'ni bloklaydi |

`lib/widgets/rotation.dart` (67 qator) — Flutter 2.0 dan beri frameworkda mavjud
`AnimatedRotation` widget'ining qo'lda yozilgan nusxasi. O'chiriladi.

### 3.7 Test

`test/widget_test.dart` — `flutter create` default shabloni. `Icons.add` ni qidiradi, lekin
ilovada bunday ikonka yo'q. Ilovaga hech qanday aloqasi yo'q, coverage nolga teng.

---

## 4. Maqsad arxitekturasi

Yondashuv: **qatlamli, lekin dependency-siz.** Holat boshqaruvi uchun Flutter'ning o'z
`ChangeNotifier` + `ListenableBuilder` juftligi ishlatiladi. 643 qatorlik ilova uchun Riverpod
yoki BLoC ortiqcha; ular bergan foydaning asosiy qismi (scoped rebuild, testable logic) bu juftlik
bilan nol dependency evaziga olinadi.

### 4.1 Fayl tuzilishi

```
lib/
├── main.dart                    # entry point: repository yuklash → controller → runApp
├── app.dart                     # TasbihApp — MaterialApp + theme tanlash
├── models/
│   ├── dhikr.dart               # const model: count + text
│   └── tasbih_snapshot.dart     # immutable holat snapshot
├── data/
│   └── tasbih_repository.dart   # SharedPreferences o'qish/yozish + himoya
├── state/
│   └── tasbih_controller.dart   # ChangeNotifier — butun biznes logika
├── theme/
│   └── app_theme.dart           # hozirgi ranglar design token sifatida
├── screens/
│   ├── light_screen.dart        # ← first_theme.dart
│   └── dark_screen.dart         # ← dark_theme.dart
└── widgets/
    ├── dhikr_label.dart         # ← listText.dart
    ├── counter_display.dart     # ← present.dart
    ├── total_badge.dart         # ← all.dart
    ├── tasbih_button.dart       # ← buttons.dart
    └── dhikr_picker_dialog.dart # ← main.dart ichidagi showDialog
```

**O'chiriladigan fayllar:**
- `lib/generated_plugin_registrant.dart` — buzilgan generated artefakt
- `lib/widgets/rotation.dart` — `AnimatedRotation` bilan almashtiriladi
- `test/widget_test.dart` — soxta test
- `ios/`, `web/`, `macos/`, `windows/`, `linux/` — Android-only qaror

### 4.2 Qatlamlar mas'uliyati

| Qatlam | Mas'uliyat | Nimaga bog'liq |
|---|---|---|
| `models/` | Ma'lumot shakli. Sof Dart, `const`, `immutable`. | hech nimaga |
| `data/` | SharedPreferences bilan muloqot, default qiymatlar, chegara tekshiruvi. | `models/` |
| `state/` | Biznes logika: hisoblash, sikl, reset, zikr tanlash. Vibratsiya trigger'i. | `models/`, `data/` |
| `screens/`, `widgets/` | Faqat ko'rsatish. Hech qanday logika yo'q. | `state/` (`ListenableBuilder` orqali) |

**Qoida:** har bir widget `const` konstruktorga ega bo'ladi (imkon bo'lganda) va **barcha
parametrlar named + `required`.** Positional parametrlar ishlatilmaydi — 3.3-bo'limdagi
chalkashlik shundan kelib chiqqan.

### 4.3 Rebuild chegaralari

Hozir har bosishda butun `MaterialApp` qayta quriladi. Yangi tuzilishda:

- `TasbihApp` — faqat `isDark` o'zgarganda qayta quriladi
- `CounterDisplay`, `TotalBadge` — o'z `ListenableBuilder` ichida, faqat raqam o'zgarganda
- `DhikrLabel` — faqat zikr almashganda
- Fon `Container` va `TasbihButton` rasmi — `const`, hech qachon qayta qurilmaydi
- `TasbihButton` `RepaintBoundary` ichida — aylanish fonni qayta chizmaydi

---

## 5. Ma'lumot va persistence

### 5.1 Kalitlar sxemasi — o'zgarmaydi

Disk'dagi kalitlar aynan saqlanadi. Bu **migratsiya kodini butunlay keraksiz qiladi** va
foydalanuvchi ma'lumotini yo'qotish riskini nolga tushiradi.

| Disk kaliti (o'zgarmaydi) | Tip | Kod ichidagi nom | Default | Himoya |
|---|---|---|---|---|
| `isDarkToSave` | bool | `isDark` | `false` | — |
| `currentToSave` | int | `current` | `0` | `>= 0` |
| `allToSave` | int | `total` | `0` | `>= 0` |
| `textCountToSave` | int | `dhikrIndex` | `0` | **`clamp(0, catalog.length - 1)`** |
| `textCountAllToSave` | int | `cycleCount` | `0` | `>= 0` |
| `countToSave` | int | — | — | o'qilmaydi, yozilmaydi (ishlatilmagan) |

Ichki nom (`total`) va disk kaliti (`allToSave`) ajralib turishi normal — repository aynan shu
tarjima uchun mavjud.

### 5.2 O'qish

```dart
// HOZIR — birinchi ochilishda crash
widget.isDark = prefs.getBool('isDarkToSave')!;

// KEYIN — default + chegara
TasbihSnapshot(
  isDark:     prefs.getBool(_kIsDark) ?? false,
  current:    math.max(0, prefs.getInt(_kCurrent) ?? 0),
  total:      math.max(0, prefs.getInt(_kTotal) ?? 0),
  dhikrIndex: (prefs.getInt(_kDhikrIndex) ?? 0)
                  .clamp(0, DhikrCatalog.all.length - 1),
  cycleCount: math.max(0, prefs.getInt(_kCycleCount) ?? 0),
)
```

`dhikrIndex` uchun `clamp` — bu yagona haqiqiy crash himoyasi (`RangeError`). Qolganlari uchun
`max(0, …)` yetarli: manfiy hisoblagich mantiqsiz, lekin crash bermaydi.

Yuklash `main()` da, `runApp()` dan **oldin**, bir marta bajariladi. `build()` hech qachon
I/O qilmaydi.

### 5.3 Yozish

- Bitta holat o'zgarishiga **bitta** yozish (hozir 4×)
- ~300 ms debounce — tez bosganda disk urilmaydi
- Ilova pauzaga o'tganda (`AppLifecycleState.paused`) majburiy flush — kutilayotgan yozuv yo'qolmaydi

### 5.4 Zikr katalogi

Hozir `mapList` — `List<Map<String, dynamic>>`, ya'ni tipsiz. `Dhikr` modeliga aylantiriladi:

```dart
@immutable
class Dhikr {
  const Dhikr({required this.count, required this.text});
  final int count;
  final String text;
}
```

To'rt zikr matni va `count` qiymatlari **aynan hozirgidek** qoladi (33, 33, 33, 1).

### 5.5 Ataylab saqlanadigan xatti-harakat

Hozirgi hisoblash mantig'ida 33 martalik zikrda ekran **0/33 dan 32/33 gacha** ko'rsatadi;
`33/33` hech qachon ko'rinmaydi — 33-bosishda darhol keyingi zikrga o'tiladi. Sabab:
`changerPlus()` da shart `textCountAll < count - 1` bo'yicha tekshiriladi, `current` va
`textCountAll` esa birga oshadi.

**Uchinchi oqibat — dialogdan zikr tanlash siklni qisqartiradi.** `selectText` `cycleCount` ga
tegmaydi (faqat indeks va `current` ni o'rnatadi). Ya'ni sikl o'rtasida, masalan `cycleCount = 15`
da boshqa 33 lik zikrni tanlasangiz, ekran `0/33` ko'rsatadi, lekin u **18 bosishdan keyin**
aylanadi, 33 dan emas.

Bu Task 10 review'ida mutatsion tekshiruv paytida aniqlandi — dastlab spec'da qayd etilmagan edi.

**Qaror: uchchala xatti-harakat ham o'zgartirilmaydi.** "UI o'zgarmasin" talabiga muvofiq. Yangi
`TasbihController` aynan shu mantiqni takrorlaydi, unit testlar bilan qulflanadi va eski kodga
qarshi differensial oracle bilan tekshiriladi (Task 10: 7 400 qadam, nol farq).

---

## 6. Tezlik rejasi

### 6.1 Assetlar

Vosita: `brew install webp` (foydalanuvchi tomonidan tasdiqlangan).

| Asset | Amal | Format | Sabab |
|---|---|---|---|
| `background.png` | 3543×4961 → **1440×2016** | **WebP lossy, q≈88** | Alpha yo'q, tekis grafika — yo'qotish ko'rinmaydi |
| `image.png` | 2500×2500 → **750×750** | **WebP lossless** | Alpha bor + oltin gradient — banding bo'lmasligi kerak |

Kutilayotgan natija: 4.7 MB → ~250 KB fayl hajmi; 91 MiB → ~13 MiB xotira.

Har bir konvertatsiyadan keyin natija vizual tekshiriladi. Agar lossy WebP fonda banding bersa,
lossless'ga o'tiladi (fayl kattaroq, lekin xotira yutug'i baribir saqlanadi).

**Ikkinchi himoya:** `cacheWidth` / `cacheHeight` qo'shiladi. Bu asset hajmidan qat'i nazar
dekod qilinadigan xotirani cheklaydi — kelajakda kimdir katta rasm qo'yib yuborsa ham himoya ishlaydi.

**Font.** `Andika-Regular.ttf` — 784 KB, subset qilinmagan. Ilova matni faqat **Kirill**
(zikrlar, "Тасбиҳ", "Жами:") va **Lotin** ("YOPISH", raqamlar). Font `fonttools` (`pyftsubset`)
bilan `U+0000-00FF` (Basic Latin + Latin-1) va `U+0400-04FF` (Cyrillic) diapazonlariga
qisqartiriladi.

Qabul mezoni — ikkalasi ham bajarilishi shart:
1. Golden testlar subset'dan keyin **piksel-ma-piksel bir xil** (barcha ekranlar va dialog)
2. Natija hajmi < 400 KB

Ikkalasidan biri bajarilmasa, font o'zgartirilmaydi va asl `.ttf` qoladi. Bu 5-fazaning
mustaqil qadami: agar u bekor qilinsa, boshqa hech narsa buzilmaydi.

### 6.2 Kod

| # | O'zgarish | Ta'sir |
|---|---|---|
| 1 | `build()` dan `getValues()` olib tashlanadi | Cheksiz rebuild loop yo'qoladi |
| 2 | Holat `main()` da bir marta yuklanadi | Diskdan o'qish 1× (hozir har frame'da) |
| 3 | `ListenableBuilder` bilan scoped rebuild | Butun `MaterialApp` o'rniga faqat raqam |
| 4 | `saveValues` 4× → 1× + debounce | Platform channel chaqiruvi 20× → 5× |
| 5 | `RepaintBoundary` tugma atrofida | Aylanish fonni qayta chizmaydi |
| 6 | `SingleChildScrollView` **saqlanadi** (quyidagi izohga qarang) | — |
| 7 | `AppBar().preferredSize.height` → `kToolbarHeight` | Har build'da `AppBar` obyekti yaratilmaydi |
| 8 | `const` konstruktorlar | O'zgarmas widget'lar umuman qayta qurilmaydi |
| 9 | `Vibration` `setState` dan chiqariladi | Side effect toza qatlamga o'tadi |
| 10 | `withOpacity` → `withValues` | Deprecation yo'qoladi, precision saqlanadi |

### 6.3 Layout tuzoqlari — tegilmasligi kerak

Refactor paytida ikkita joy "xato" ko'rinadi, lekin ularni "tuzatish" layoutni buzadi.

**`AppBar().preferredSize.height` aslida 56, 45 emas.**

`lib/screens/first_theme.dart:57-58` da:

```dart
height: MediaQuery.of(context).size.height - AppBar().preferredSize.height
```

Bu yerdagi `AppBar()` — **yangi, default** AppBar obyekti. Unda `toolbarHeight` berilmagan,
shuning uchun `preferredSize.height` = `kToolbarHeight` = **56.0**. Ayni paytda ekrandagi
haqiqiy AppBar `toolbarHeight: 45` bilan yaratilgan (`first_theme.dart:27`).

Ya'ni layout matematikasi 45 emas, **56** ni ayiradi. Bu ehtimol asl muallifning xatosi, lekin
hozirgi ko'rinish shunga qurilgan.

- ✅ To'g'ri almashtirish: `kToolbarHeight` — aynan 56.0, ko'rinish o'zgarmaydi
- ❌ **Qilinmaydi:** `45` yoki `Scaffold.of(context).appBarMaxHeight` — layout 11 px siljiydi

**`SingleChildScrollView` olib tashlanmaydi.**

Tuzilma: `SafeArea > SingleChildScrollView > Container(height: ekran − 56)`.

`SafeArea` ichidagi mavjud joy = `ekran − statusBar − navBar − 45`. Zamonaviy qurilmada
`statusBar + navBar + 45 > 56`, demak `Container` mavjud joydan **baland** va scroll view
haqiqatan ham ozgina scroll qiladi. Uni olib tashlash `RenderFlex overflow` beradi.

Scroll view saqlanadi. Bu punkt dastlabki tahlilda "keraksiz" deb belgilangan edi — layout
matematikasi tekshirilgandan keyin xato ekani aniqlandi.

---

## 7. Android va Play Store

### 7.1 Toolchain

Quyidagi raqamlar Flutter SDK'ning **o'zidan** olingan (`FlutterPluginConstants.kt` va
`flutter create` shablonidan), taxmin emas:

| Komponent | Hozir | Maqsad |
|---|---|---|
| Gradle | 6.7 | **8.14** |
| AGP | 4.1.0 | **8.11.1** |
| Kotlin | 1.5.0 | **2.2.20** |
| Java | 8 | **17** |
| compileSdk | 31 | **36** |
| targetSdk | 30 | **36** |
| minSdk | 16 | **24** |
| NDK | — | **28.2.13676358** |
| DSL | Groovy (`.gradle`) | **Kotlin (`.gradle.kts`)** |

> **Muhim ogohlantirish:** bu raqamlar Flutter `3.47.0-0.3.pre` (**main** kanali) dan olindi.
> 1-faza `stable` kanalga o'tishni o'z ichiga oladi, shundan keyin bu jadval `stable` shablonidan
> **qayta tekshiriladi** va farq bo'lsa yangilanadi. Implementatsiya `stable` raqamlariga tayanadi.

`minSdk 16 → 24` oqibati: Android 4.1–6.0 qurilmalar yangilanish olmaydi. Flutter'ning o'zi endi
API 24 dan pastini qo'llab-quvvatlamaydi, ya'ni tanlov yo'q. 2026-yilda bu faol qurilmalarning
~1% dan kami.

### 7.2 Konfiguratsiya o'zgarishlari

- `android/settings.gradle` → `settings.gradle.kts` (`pluginManagement` + `plugins {}` DSL)
- `android/build.gradle` → `build.gradle.kts`
- `android/app/build.gradle` → `app/build.gradle.kts`
- `namespace = "uz.iportal.tasbih01.tasbih"` qo'shiladi; manifest'dan `package=` olib tashlanadi
- `applicationId = "uz.iportal.tasbih01.tasbih"` — **o'zgarmaydi**
- `android.enableJetifier=true` **o'chiriladi** (build tezlashadi)
- `gradle.properties` heap sozlamalari yangi shablon bo'yicha
- `storeFile` → nisbiy yo'l (`key.jks`), Linux yo'li tuzatiladi
- Release'ga R8 `minifyEnabled` + `shrinkResources` yoqiladi

### 7.3 Manifest

Qo'shiladi:
- `android:exported="true"` (intent-filter'li activity uchun majburiy)
- `android:name="${applicationName}"`
- `<queries>` — `PROCESS_TEXT` intent

Olib tashlanadi:
- `package=` atributi
- `SplashScreenDrawable` meta-data (deprecated)

Saqlanadi:
- `<uses-permission android:name="android.permission.VIBRATE"/>` (`vibration` paketi uchun kerak)
- `android:label="tasbih"`, ikonka, `NormalTheme` meta-data

### 7.4 Release

- Flutter kanali: **`main` → `stable`** (Flutter hujjatlari `stable` ni production uchun tavsiya qiladi)
- `versionCode`: Play Console'dagi hozirgi qiymat + 1. Aniq raqamni foydalanuvchi release
  bosqichidan oldin beradi; `pubspec.yaml` dagi `version:` shunga ko'ra o'rnatiladi.
- Build **faqat CI'da** (loyiha qoidasi: lokal production build yo'q)

> **Signing key xavfi.** `android/app/key.jks` va `android/key.properties` faqat shu kompyuterda
> mavjud (git'da yo'q — bu to'g'ri). Ular yo'qolsa, bu ilovani Play Store'da **hech qachon
> yangilab bo'lmaydi**. Ish boshlanishidan oldin ikkalasi shifrlangan backup'ga (parol menejeri
> yoki shifrlangan disk) nusxalanishi shart. Bu 0-fazaning birinchi qadami.

---

## 8. Test strategiyasi

### 8.1 Golden testlar — "UI o'zgarmadi" ni isbotlash

"Menimcha bir xil ko'rinyapti" — bu dalil emas. Golden (snapshot) testlar buni o'lchanadigan
faktga aylantiradi:

```
2-faza:  faqat 3 ta compile error tuzatiladi (boshqa hech narsa)
         → ilova ishga tushadi
         → golden'lar olinadi (asl assetlar bilan)

4-faza:  to'liq arxitektura refactor
         → o'sha golden'lar QAYTA ISHLATILADI
         → piksel-ma-piksel bir xil bo'lishi SHART

5-faza:  asset optimizatsiyasi
         → golden'lar qayta baseline qilinadi
         → farq QO'LDA vizual ko'rib chiqiladi va tasdiqlanadi
```

Bu tartib ataylab: refactor — regressiya eng ehtimolli va eng ko'rinmas joy, shuning uchun unga
eng qattiq tekshiruv qo'llanadi. Asset o'zgarishi esa ataylab qilingan va ko'rinadigan o'zgarish,
uni avtomatik emas, odam tasdiqlaydi.

Golden qamrovi: light screen, dark screen, zikr tanlash dialogi.

### 8.2 Unit testlar

**`TasbihController`** — asosiy mantiq:
- Bosish `current` va `total` ni oshiradi
- 33-bosishda keyingi zikrga o'tadi va `current` nolga tushadi
- Oxirgi zikrdan keyin siklni boshiga qaytaradi
- `reset()` barcha hisoblagichlarni nolga tushiradi
- Dialogdan zikr tanlash `dhikrIndex` ni o'rnatadi va `current` ni nollaydi
- Theme almashish `isDark` ni teskarilaydi
- **5.5-bo'limdagi `0/33 … 32/33` xatti-harakati qulflanadi** — kelajakda kimdir "tuzatib"
  qo'ymasligi uchun

**`TasbihRepository`** — `SharedPreferences.setMockInitialValues` bilan:
- Bo'sh storage (birinchi ochilish) → default qiymatlar, crash yo'q
- Real eski ma'lumot → to'g'ri o'qiladi
- Buzilgan `textCountToSave` (masalan `7`) → clamp ishlaydi, RangeError yo'q
- Manfiy qiymatlar → clamp ishlaydi
- Yozish to'g'ri kalitlarga tushadi

### 8.3 Widget testlar

- Tugma bosish `CounterDisplay` matnini yangilaydi
- AppBar ikonkasi theme'ni almashtiradi
- `DhikrLabel` bosish dialogni ochadi; dialogdan tanlash matnni o'zgartiradi
- Reset ikonkasi hisoblagichni nollaydi

### 8.4 Maqsad

`flutter test --coverage` bilan **≥ 80%**. Asosiy e'tibor `state/` va `data/` qatlamlariga —
u yerda haqiqiy mantiq bor.

---

## 9. Fazalar

| Faza | Mazmun | Tekshiruv |
|---|---|---|
| **0** | Xavfsizlik: keystore backup, yangi branch | `key.jks` + `key.properties` backup'da |
| **1** | `flutter channel stable`; 7.1-jadvalni stable shablonidan qayta tekshirish | `flutter --version` = stable |
| **2** | Minimal compile fix (3 error) + golden baseline | `flutter analyze` toza; golden'lar yozildi |
| **3** | Android toolchain: `.kts`, AGP/Gradle/Kotlin/SDK, manifest, signing yo'li | `flutter run` qurilmada ishlaydi |
| **4** | Arxitektura refactor (4-bo'lim) + persistence (5-bo'lim) | Golden'lar **o'zgarmagan**; `flutter analyze` toza |
| **5** | Assetlar + tezlik (6-bo'lim) | Golden'lar qayta baseline + vizual tasdiq; xotira o'lchandi |
| **6** | Test to'plami 80%+ ga | `flutter test --coverage` |
| **7** | Release tayyorgarligi: `versionCode`, R8, `pubspec` versiyasi | CI build yashil |

Har faza alohida commit. Faza 4 va 5 orasida golden farqi bo'lmasligi — bu spec'ning eng muhim
avtomatik tekshiruvi.

---

## 10. Risklar

| Risk | Ehtimollik | Ta'sir | Yumshatish |
|---|---|---|---|
| Signing key yo'qoladi | Past | **Falokat** — ilovani boshqa yangilab bo'lmaydi | 0-faza: majburiy backup |
| `stable` kanalda 7.1-jadval boshqacha | O'rta | Past | 1-faza aynan shuni qayta tekshiradi |
| WebP lossy fonda banding beradi | O'rta | Past | Vizual tekshiruv; lossless'ga qaytish |
| Refactor sezilmas UI regressiyasi keltiradi | O'rta | O'rta | Golden testlar (8.1) |
| Play Console'dagi `versionCode` kutilganidan katta | O'rta | Past | Yuklashdan oldin foydalanuvchidan aniq raqam olinadi |
| minSdk 24 eski qurilma foydalanuvchilarini uzadi | Yuqori | Past | Muqarrar — Flutter API < 24 ni qo'llab-quvvatlamaydi |
| Font subset matnni buzadi (Kirill) | Past | O'rta | Ixtiyoriy qadam; shubha bo'lsa font tegilmaydi |

---

## 11. Ko'lamdan tashqarida

Bular **ataylab** qilinmaydi:

- Dizayn yangilanishi, Material 3 ga o'tish, yangi ranglar
- Yangi funksiyalar (statistika, kunlik maqsad, bildirishnoma, zikr kutubxonasini kengaytirish)
- Lokalizatsiya / i18n
- iOS, web, desktop qo'llab-quvvatlash
- Riverpod / BLoC / boshqa state management kutubxonasi
- Backend, sinxronizatsiya, hisob (account)
- Hisoblash xatti-harakatini "tuzatish" (5.5-bo'limga qarang)

Bular kelajakdagi alohida spec'lar mavzusi bo'lishi mumkin.
