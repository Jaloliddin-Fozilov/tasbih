# Loyiha konteksti — boshqa kompyuterda davom ettirish uchun

Oxirgi yangilanish: 2026-08-04

Bu hujjat butun modernizatsiya ishining holatini saqlaydi. Yangi mashinada
yoki yangi sessiyada shuni o'qish kifoya.

---

## 1. Birinchi navbatda: git'da BO'LMAGAN, lekin build uchun SHART bo'lgan fayllar

Bu uchtasiz **signed release build qilib bo'lmaydi**. Ular `.gitignore` da va
bu ataylab — keystore hech qachon repoga qo'yilmaydi.

| Fayl | Nima | Qayerdan olinadi |
|---|---|---|
| `android/app/key.jks` | **Release signing keystore** | Faqat eski mashinada. Nusxa oling. |
| `android/key.properties` | Keystore paroli va aliasi | Faqat eski mashinada. |
| `android/local.properties` | SDK yo'llari | Yangi mashinada o'zi yaratiladi |

### `key.jks` — eng muhim fayl

Bu ilovaning Play Store'dagi yagona kaliti. **Yo'qolsa, ilovani boshqa hech
qachon yangilab bo'lmaydi** — Play boshqa kalit bilan imzolangan bundle'ni
qabul qilmaydi va ilovani o'chirib qayta chop etishdan boshqa yo'l qolmaydi
(bu esa barcha o'rnatishlar, sharhlar va reytingni yo'qotadi).

Tekshirilgan xususiyatlari:

```
turi:        PKCS12
alias:       key0
yaratilgan:  2022-07-07
SHA-256:     55:1A:AB:CA:6B:FC:1A:33:02:8C:39:50:3B:5F:7A:E3:
             D3:AF:1B:47:30:32:BA:DB:CB:CC:1C:3E:6C:53:EB:03
```

Yangi mashinada tekshirish:

```bash
keytool -list -keystore android/app/key.jks \
  -storepass "$(grep -E '^storePassword' android/key.properties | cut -d= -f2-)"
```

SHA-256 yuqoridagiga mos kelishi shart.

### `key.properties` mazmuni

```properties
storePassword=<parol>
keyPassword=<parol>
keyAlias=key0
storeFile=key.jks
```

`storeFile` **nisbiy** bo'lishi shart. U `:app` moduliga nisbatan hal
qilinadi, ya'ni `android/app/key.jks`. Bir paytlar u yerda Linux yo'li
(`/home/jaloliddin/...`) turgan edi va release build shu sababdan yiqilardi.

> Diqqat: `build.gradle.kts` da ikkita turli baza ishlatiladi va ularni
> "izchillik uchun" tekislash signing'ni buzadi:
> * `file("key.jks")` → `android/app/key.jks` (`:app` moduli)
> * `rootProject.file("key.properties")` → `android/key.properties`

### `local.properties`

Yangi mashinada `flutter pub get` yoki `flutter build` uni o'zi yaratadi.
Qo'lda kerak bo'lsa:

```properties
sdk.dir=/Users/<user>/Library/Android/sdk
flutter.sdk=/Users/<user>/development/flutter
```

`flutter.versionName` va `flutter.versionCode` qatorlarini **qo'lda
yozmang** — `flutter build` ularni har safar `pubspec.yaml` dan qayta
yozadi.

---

## 2. Hozirgi holat

### Branchlar

| Branch | Holat |
|---|---|
| `master` | `3892169`, 2022-09-03 dan beri o'zgarmagan. Play'dagi 2.0.0 shu yerda. |
| **`chore/android-modernization`** | **Faol ish.** PR [#2](https://github.com/Jaloliddin-Fozilov/tasbih/pull/2). |
| `chore/modernization-2026` | Yopilgan PR [#1](https://github.com/Jaloliddin-Fozilov/tasbih/pull/1). Noto'g'ri bazadan. Qiymatli hujjatlar shu yerda — pastga qarang. |

### Versiyalar

| versionCode | versionName | Holat |
|---|---|---|
| 3 | 2.0.0 | **Play'da faol**, foydalanuvchilarda |
| 4 | 2.1.0 | Yuklangan, lekin **noto'g'ri koddan** — ko'p tillilik yo'q. Ishlatmang. |
| 5 | 2.1.1 | Yuklangan, to'g'ri kod, asset optimizatsiyasisiz |
| **6** | **2.1.2** | Keyingi build — asset optimizatsiyasi bilan |

`versionCode` — bu **yuklash hisoblagichi**, commit hisoblagichi emas.
Play qabul qilgan har bir bundle uchun bittadan oshiriladi.

### Toolchain (qat'iy)

```
Flutter  3.44.8   stable
Dart     3.12.2
Gradle   9.1.0
AGP      9.0.1
Kotlin   2.3.20
Java     17
compileSdk 36 / targetSdk 36 / minSdk 24
```

Bular `flutter create` ning stable Flutter 3.44.8 dagi chiqishi. **Android
Studio ularni doimo yangilashga urinadi** — "Upgrade Gradle plugin" yoki
"AGP Upgrade Assistant" taklifini **rad eting**. Bu ish davomida u uch
marta AGP'ni `9.3.1` ga o'zgartirdi va har safar qaytarildi.

Sabab: AGP 9.1 dan yuqorisi Flutter'ning `maxKnownAndSupportedAgpVersion`
chegarasidan tashqarida, va AGP 9.3+ Flutter shabloni talab qiladigan
`android.newDsl=false` / `android.builtInKotlin=false` flaglarini
deprecated deb belgilaydi.

---

## 3. Bajarilgan ish (PR #2)

Play blokeri ochildi: `targetSdk 30` → **36**. Ilova 2022-yildan beri
yangilanmayotgan edi, chunki Play 35+ talab qiladi.

| | Avval | Hozir |
|---|---|---|
| Gradle / AGP / Kotlin / Java | 6.7 / 4.1.0 / 1.5.0 / 8 | 9.1.0 / 9.0.1 / 2.3.20 / 17 |
| compileSdk / targetSdk / minSdk | 31 / 30 / 16 | 36 / 36 / 24 |
| Build fayllari | Groovy | Kotlin DSL |
| Platformalar | 6 ta | 1 ta (Android) |
| `assets/` | 5466 KB | **944 KB** |
| Dekod qilingan rasm xotirasi | ~95 MB | **13.5 MB** |

Dart tomonida **minimal** o'zgarish: `bodyText2` → `bodyMedium`,
`useMaterial3: false`, SDK constraint. Arxitektura tegilmagan,
ko'p tillilik butun.

### Assetlar

```
background   3543x4961 → 1439x2016    3160 KB → 201 KB   WebP lossy q88
image        2500x2500 →   750x750    1446 KB → 330 KB   WebP lossless
4 bayroq       512x512 →   144x144      79 KB →  17 KB   WebP lossless
shrift                                  766 KB → 304 KB   subset
```

Fon lossy — u alpha'siz tekis vektor grafika, banding tekshirilgan va yo'q.
Mandala va bayroqlar lossless — ularda alpha va gradient bor.

Shrift subseti diapazonlari: `U+0000-00FF`, `U+0100-017F` (turkcha `ğ İ Ş ş`),
`U+0180-024F`, `U+0400-04FF` (kirill), `U+2010-2027` (tinish belgilari).
Beshta i18n fayli va Dart literallari ishlatadigan **107 ta belgining
hammasi** subset'da borligi glif-ma-glif tekshirilgan.

`ResizeImage` va `cacheWidth` har bir chaqiruv joyida dekod o'lchamini
cheklaydi — kelajakda katta asset qo'yilsa ham muammo qaytmaydi.

---

## 4. HECH QACHON qurilmada tekshirilmagan

Bu ro'yxat muhim. Butun ish davomida Android qurilma ham, emulyator ham
bo'lmagan (`system-images/` bo'sh, AVD ishlamaydi).

**Yashil testlar "qurilmada ishlaydi" degani emas.**

### R8 plugin sinflarini o'chirib yubormagani

`android/app/proguard-rules.pro` da `vibration` va `device_info_plus`
uchun `-keep` qoidalari bor. Ikkalasi ham faqat platform channel orqali
chaqiriladi — R8 Dart tomonidan ularga havola ko'rmaydi.

Alomat: ilova ochiladi, hisob oshadi, lekin **vibratsiya yo'q**, yoki
zikr almashganda `MissingPluginException` bilan crash.

### SharedPreferences jarayon qayta ishga tushganda

Diskdagi kalitlar 2021-yilgi nomlarda: `isDarkToSave`, `currentToSave`,
`allToSave`, `textCountToSave`, `textCountAllToSave`, `countToSave`, plus
`languageCode` va `languageSelected`. Kod darajasida tegilmagan, lekin
haqiqiy XML o'qilishi R8 bilan birga sinalmagan.

Sinov: ilovani yopib qayta oching → "Жами" raqami saqlanganmi.

### Edge-to-edge — eng o'tkir xavf

`targetSdk 36` uni **majburiy** qiladi. Android 16 da
`windowOptOutEdgeToEdgeEnforcement` butunlay e'tiborsiz qoldiriladi —
chiqish yo'li yo'q. Ilova oynasi status bar va navigatsiya paneli ortiga
cho'ziladi.

`lib/screens/first_theme.dart` da `SafeArea` bor.
`lib/screens/dark_theme.dart` da **yo'q**, va u `MediaQuery.size.height`
to'liq balandligini ishlatadi.

Sinov: har ikki ekranda matn status bar yoki gesture bar ostiga
kirmayaptimi, overflow chizig'i yo'qmi. Telefonni burab ham ko'ring.

---

## 5. Keyingi qadamlar

### Darhol

1. **PR [#2](https://github.com/Jaloliddin-Fozilov/tasbih/pull/2) ni merge qiling** — Play blokerini ochadi.
2. `flutter build appbundle --release` → `6.aab`
3. **Internal testing** trekiga yuklang, production'ga emas. Ilova 177
   mamlakatda; yuqoridagi uchta narsa tekshirilmagan.
4. Qurilmada 4-bo'limdagi ro'yxatni bajaring.

### Keyingi release uchun (hujjatlashtirilgan TODO)

`android/app/proguard-rules.pro` da:

```proguard
-keep class io.flutter.** { *; }
```

Bu qoida ~438 ta Flutter embedding sinfini qotirib qo'yadi. Play buni
ko'rib "Оптимизация приложения: Средний, 50%" deb baholaydi. Flutter'ning
o'zi bunday keng qoida ishlatmaydi — u faqat quyidagini yozadi:

```proguard
-if class * implements io.flutter.embedding.engine.plugins.FlutterPlugin
-keep,allowshrinking,allowobfuscation class <1>
```

Uni olib tashlash to'g'ri, lekin xatosi **runtime'da** chiqadi (kesilgan
plugin), shuning uchun faqat qurilmada tekshirish imkoni bo'lganda qiling.
`-dontwarn com.google.android.play.core.**` esa **qolishi shart** — u
aynan shu keng qoida tortib keladigan havolalarni yopadi.

### Uzoq muddatli: Dart refaktoringi

`lib/main.dart` hali ham 377 qator, holat `StatefulWidget` ning mutable
maydonlarida, `build()` toza emas. Bu **alohida PR** bo'lishi kerak,
`origin/master` dan.

Yopilgan PR [#1](https://github.com/Jaloliddin-Fozilov/tasbih/pull/1)
branch'ida (`chore/modernization-2026`) shu ish bir marta bajarilgan —
noto'g'ri bazada, lekin **usullar va hujjatlar qiymatli**:

* `docs/superpowers/specs/2026-08-01-tasbih-modernization-design.md`
* `docs/superpowers/plans/2026-08-01-tasbih-modernization.md` — 18 taskli reja

Undagi qayta ishlatiladigan yondashuvlar:

* **Golden gate** — refaktoringdan **oldin** to'rtta ekran suratini olish,
  keyin refaktoringdan so'ng ularning bit-ma-bit mos kelishini talab qilish
* **Mutatsion tekshiruv** — testni ataylab buzilgan implementatsiyaga
  qarshi ishga tushirish. Bu usul o'sha ishda beshta bo'sh testni ochdi
* **Differensial oracle** — eski mantiqni repodan tashqarida qayta qurib,
  ikkala implementatsiyani bir xil ketma-ketlikdan o'tkazish va **har
  qadamda** solishtirish (yakuniy holatda emas — xato kiritilib keyin
  reset bilan yuvilib ketishi mumkin)

---

## 6. Bu ishda o'rganilgan tuzoqlar

Bularning har biri haqiqatan sodir bo'lgan.

### `git fetch` — birinchi buyruq

Butun birinchi modernizatsiya **eskirgan lokal `master`** dan qurilgan.
`origin/master` 8 commit oldinda edi va unda ko'p tillilik bor edi. Natijada
ish qayta boshlangan.

Dalil ko'z oldida edi: Play `2.0.0 / 3` deb turgan, repo `1.0.0 / 1`.
U tekshirilmasdan "ehtimol build paytida qo'lda berilgan" deb izohlangan.

**Ish boshlashdan oldin har doim: `git fetch && git log origin/master`.**

### `flutter analyze` pub-cache paketlarini kompilyatsiya qilmaydi

`win32 5.0.3` Dart 3.12 da kompilyatsiya bo'lmaydi
(`UnmodifiableUint8ListView` Dart 3.4 da olib tashlangan). `flutter analyze`
buni **hech qachon ko'rmaydi**. Faqat `flutter test` yoki release build
ochadi. Bu xato ikki marta chiqdi — ikkinchi marta yangi branch'da, chunki
`pubspec.lock` master'dan olindi va tuzatish eski branch bilan qolib ketdi.

### macOS karantin bayrog'i

`android/gradlew` bajarilmasdi:
`Flutter failed to run ... read/write permissions`. Sabab `ls -la` dagi
bitta `@` belgisi edi — `com.apple.quarantine`, Telegram qo'ygan (loyiha
shu orqali Linux mashinasidan ko'chirilgan).

```bash
xattr -d com.apple.quarantine android/gradlew
```

### R8 keng keep qoidasi muammoni **yaratdi**

Birinchi release build `Missing classes detected while running R8` bilan
yiqildi. Sabab: `-keep class io.flutter.** { *; }` `FlutterPlayStoreSplitApplication`
ni saqlashga majburlaydi, R8 esa uning Play Core ota-sinfini topa olmaydi.
Manifest `android:name="${applicationName}"` ishlatadi, ya'ni o'sha sinf
umuman chaqirilmaydi — keep qoidasisiz R8 uni tashlab yuborardi.

Himoya chorasi muammoning o'zi bo'lib chiqdi.

### AGP 8+ `package=` ni **uchchala** manifestda rad etadi

`src/main/`, `src/debug/`, `src/profile/` — faqat `main` ni tuzatish
debug va profile build'larni buzilgan holda qoldiradi.

### `flutter create` — versiya haqiqatining manbai

Spec'dagi AGP jadvali `main` kanaldan olingan edi va u stable'dan **bir
major versiya orqada** chiqdi (main checkout 4 oy eski edi). Toolchain
versiyalarini har doim `flutter create` shablonidan oling, hujjatdan emas.
