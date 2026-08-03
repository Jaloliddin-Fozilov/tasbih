# Tasbih Modernization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 2021-yilgi Tasbih ilovasini kompilyatsiya bo'ladigan, tez va Play Store talablariga javob beradigan holatga keltirish — foydalanuvchi ko'radigan hech narsani o'zgartirmasdan.

**Architecture:** Qatlamli struktura (`models` → `data` → `state` → `screens`/`widgets`), holat boshqaruvi Flutter'ning o'z `ValueNotifier` / `ValueListenableBuilder` juftligida — yangi runtime dependency yo'q. Android tomoni Kotlin DSL Gradle'ga o'tadi. "UI o'zgarmadi" da'vosi golden testlar bilan isbotlanadi: baseline refactor'dan **oldin** olinadi.

**Tech Stack:** Flutter 3.44.8 (stable), Dart 3.12.2, `shared_preferences ^2.5.5`, `vibration ^3.2.0`, AGP 9.0.1, Gradle 9.1.0, Kotlin 2.3.20, Java 17.

> **Task 2 dan keyin yangilandi.** Spec'dagi Android jadvali `main` kanalidan olingan edi (AGP 8.11.1 / Gradle 8.14 / Kotlin 2.2.20). O'lchash ko'rsatdiki `stable` **AGP 9 avlodida**. Sabab: `main` checkout 4 oy eski (2026-03-25), `stable 3.44.8` esa 2026-07-23 da chiqqan — ya'ni katta raqamli main kanalda eskiroq Android toolchain turgan. Tasdiqlangan qiymatlar: `docs/superpowers/plans/toolchain-verified.md`.

**Spec:** `docs/superpowers/specs/2026-08-01-tasbih-modernization-design.md`
**Branch:** `chore/modernization-2026`

---

## Global Constraints

Bular **har bir task**ga tegishli. Har qanday qadam bulardan birini buzsa — qadam noto'g'ri.

- **UI piksel-ma-piksel o'zgarmaydi.** Ranglar, o'lchamlar, joylashuv, animatsiya, hisoblash xatti-harakati — hammasi aynan hozirgidek.
- **`applicationId = "uz.iportal.tasbih01.tasbih"`** — o'zgarmaydi.
- **SharedPreferences disk kalitlari o'zgarmaydi:** `isDarkToSave`, `currentToSave`, `allToSave`, `textCountToSave`, `textCountAllToSave`.

  **`countToSave` — ataylab tark etiladi. Bu ma'lumot yo'qotish emas**, quyida isbot:

  Eski kod oltinchi kalitni ham yozadi, lekin u **o'lik holat**. `widget.count` faqat `saveValues()` ga argument bo'ladi (`main.dart:104,120,132,144,155,205`), `:59` da qayta o'qiladi va `:96` da `33` ga qo'yiladi — **hech qanday widget'ga uzatilmaydi**. `home:` da `FirstTheme` ga uzatiladigan sakkiz argument ichida u yo'q, va ekrandagi maxraj `Present(count: textMap[textCount]['count'])` — ya'ni katalogdan, `widget.count` dan emas.

  Ya'ni u har doim `33` ni saqlaydi va hech qachon ko'rinmaydi. Yangi kod uni o'qimaydi va yozmaydi; diskdagi mavjud qiymat **o'chirilmaydi**, shunchaki e'tiborsiz qoldiriladi.

  > Bu ikki marta qayta tekshirilgan (Task 4 va Task 5 review'lari qarama-qarshi xulosa chiqargan edi). Qayta muhokama qilmang — yuqoridagi qator raqamlari bo'yicha tekshiring.
- **Faqat Android.** `ios/`, `web/`, `macos/`, `windows/`, `linux/` o'chiriladi.
- **Yangi runtime dependency qo'shilmaydi.** Faqat mavjudlari yangilanadi; `animated_rotation` o'chiriladi.
- **Lokal production build taqiqlangan.** `flutter build …` ishlatilmaydi. `flutter run`, `flutter run --release`, `flutter test`, `flutter analyze`, `flutter pub get` — ruxsat etilgan.
- **Barcha widget parametrlari `named` + `required`.** Qoida **ikki va undan ortiq** parametrli konstruktorlarga tegishli — u spec 3.3 dagi muammodan kelib chiqqan, ya'ni `FirstTheme` ga uzatilgan 8 ta positional argumentdan, ularning to'rttasi `int` edi va o'rnini almashtirsangiz kompilyator hech narsa demasdi. Bitta parametrli xususiy konstruktor (masalan `TasbihRepository(this._prefs)`) bu xavfni tug'dirmaydi va o'zgartirilmaydi.
- **`SharedPreferencesAsync` / `SharedPreferencesWithCache` ga O'TMANG**, garchi paket hujjatlari "legacy API" deb tavsiya qilsa ham. Eski API har bir kalitga `flutter.` prefiksini qo'shadi — qurilmadagi haqiqiy kalitlar `flutter.allToSave` ko'rinishida. Yangi API prefiks qo'shmaydi va Android'da DataStore backend'iga o'tadi, ya'ni **mavjud har bir foydalanuvchining hisoblagichi nolga tushadi**. `SharedPreferences.getInstance()` da qoling; `setPrefix()` hech qachon chaqirilmaydi.
- **Har fayl bitta mas'uliyatga ega.** 200–400 qator odatiy, 800 maksimum.
- **`flutter analyze` boshqaruvi.** Yakuniy maqsad — **0 issue**, lekin unga faqat Task 14 da yetiladi: qolgan barcha issue'lar eski `lib/main.dart`, `lib/screens/` va `lib/widgets/` fayllarida, ular esa aynan o'sha yerda o'chiriladi. Task 8–13 uchun mezon boshqacha: **hisob 19 da qolishi va yangi fayllardan bittasi ham chiqmasligi**. Ya'ni "19" — bu qabul qilingan baseline, muvaffaqiyatsizlik emas.
- **Commit formati:** `<type>: <description>` — `feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `ci`.
- **Test fixture'larida har bir maydonga BOSHQA qiymat bering.** Ikki maydon bir xil qiymat tutsa, ularni almashtirib yuborgan xato ko'rinmaydi va test o'tib ketadi. Bu Task 9 da haqiqatan sodir bo'ldi: `currentToSave: 12` va `textCountAllToSave: 12` bir xil edi, natijada kalitlarni almashtirib yuboradigan mutant testlardan **omon o'tdi** — ya'ni maydon↔kalit tarjimasi bilan shug'ullanadigan qatlamning asosiy vazifasi umuman tekshirilmagan edi.
- **"O'lik kod"ga o'xshaydigan uchta narsa — tegmang.** Uchalasi ham ko'rinishga ta'sir qiladi va uchalasini ham tozalash golden'larni yiqitadi:
  1. `Border.all(color: Colors.transparent)` — shaffof, lekin default `width: 1.0` bolani har tomondan 1 px ichkariga suradi. O'chirilsa panel har o'qda 2 px kichrayadi. (`total_badge.dart`, `dhikr_label.dart`)
  2. `SingleChildScrollView` — **qurilmaga bog'liq**, va golden'lar uni himoya QILMAYDI. Task 14 review'i o'lchagan: nol insetli golden sirtida bola (2344) viewport (2344) bilan teng, scroll umuman yo'q va uni olib tashlash bit-ma-bit bir xil render beradi. Real qurilmada esa (inset 100/60) viewport 2195 ga tushadi, scroll 149 px bo'ladi va olib tashlash `DhikrLabel` ni **74.5 px siljitadi**. `RenderFlex overflow` esa **bo'lmaydi** — `takeException()` `null` qaytaradi, chunki `Container` clamp qilinadi va markazlashgan `Column` qaytadan markazlashadi. (`light_screen.dart`)
  3. `kToolbarHeight` (= **56**) — eski kod `AppBar().preferredSize.height` yozgan, u default AppBar yaratib 56 qaytaradi. Ekrandagi AppBar esa `toolbarHeight: 45`. Uni 45 ga "tuzatish" layoutni 11 px siljitadi. (`light_screen.dart`)
- **Brief — rejaning muzlatilgan nusxasi.** Reja bajarilish davomida tuzatilsa, allaqachon ajratilgan brief'ga bu yetib bormaydi. Bu haqiqatan sodir bo'ldi: fixture-distinctness qoidasi qo'shilgan commit'dan **keyingi** commit uni buzdi, chunki o'sha taskning brief'i qoidadan oldin ajratilgan edi. Yangi global qoida qo'shilganda uni ishlab turgan tasklarning dispatch matnida ham takrorlang.
- **Testni sindirib ko'ring.** Yangi test yozganda uni ataylab buzilgan implementatsiyaga qarshi ishga tushiring. Test yashil bo'lib qolsa, u hech narsani himoya qilmaydi. Bu loyihada shu usul uch xil bo'sh testni ochdi: kanonikalizatsiya tufayli maydonlarni umuman taqqoslamagan tenglik testi, yetishmayotgan gliflar bir xil kvadrat bo'lgani uchun ikonkalarga ko'r golden'lar, va nuqsonni kutilgan natija sifatida qotirib qo'ygan test.
- **Git staging.** Faqat task nomlagan fayllar stage qilinadi. **`git add -A`, `git add .` va yalang'och `git add -u` taqiqlangan** — ishchi katalogda boshqa tasklarga tegishli commit qilinmagan o'zgarishlar bor va ular jim-jitlik bilan commit'ga tushib ketadi. Yo'l bilan cheklangan shakl (`git add -u lib/`) ruxsat etilgan. `git rm` mahalliy o'zgarishi bor faylda rad etadi — bunday holatda avval o'zgarish yangi faylga ko'chirilganini tekshiring, keyin `-f` qo'shing.
- **Toolchain qulflangan: Flutter 3.44.8 / Dart 3.12.2, stable, macOS arm64.** Golden'lar aynan shu muhitda olingan va taqqoslash **nol dopusk** bilan (`LocalFileComparator`) bajariladi. Boshqa SDK yoki boshqa host glif antialiasing'ini o'zgartiradi va to'rttala golden'ni refactor'ga aloqasi bo'lmagan sababdan yiqitadi. Reja tugagunicha `flutter upgrade` qilinmaydi.

### Qat'iy qiymatlar (o'zgartirilmaydi)

| Nom | Qiymat | Manba |
|---|---|---|
| Navy (asosiy) | `Color.fromRGBO(2, 25, 69, 1)` | `main.dart:230` |
| Gold (matn) | `Color.fromRGBO(224, 191, 94, 1)` | `main.dart:235` |
| Panel (yarim shaffof) | `Color(0xff021233)`, alpha `0.8` | `all.dart:20`, `listText.dart:30` |
| Dark AppBar | `Color.fromARGB(31, 103, 103, 103)` | `dark_theme.dart:22` |
| AppBar `toolbarHeight` | `45` | `first_theme.dart:27`, `dark_theme.dart:21` |
| Layoutda ayiriladigan balandlik | `kToolbarHeight` (= **56.0**, 45 emas) | spec 6.3 |
| Tugma rasm kengligi | `250` | `buttons.dart:35` |
| Bosishdagi burilish | `15` gradus, `300 ms`, `Curves.linear` | `buttons.dart:20-21` |
| Zikr almashish vibratsiyasi | `350 ms` | `main.dart:117,127` |
| Reset vibratsiyasi | `500 ms` | `main.dart:97` |
| Hisoblagich shrifti | `72`, `FontWeight.bold` | `present.dart:22` |
| "Жами:" shrifti | `22` | `all.dart:24` |
| Zikr matni shrifti | `count == 1 ? 14 : 24`, bold | `listText.dart:36-38` |
| Dark ekran raqami | `90`, oq | `dark_theme.dart:59-60` |
| Dark ekran `Center.heightFactor` | `4.3` | `dark_theme.dart:55` |

---

## File Structure

### Yaratiladi

| Fayl | Mas'uliyat |
|---|---|
| `lib/app.dart` | `TasbihApp` — `MaterialApp`, theme tanlash, lifecycle flush |
| `lib/models/dhikr.dart` | `Dhikr` modeli + `DhikrCatalog` (4 ta zikr) |
| `lib/models/tasbih_snapshot.dart` | `TasbihSnapshot` — immutable holat + `copyWith` |
| `lib/data/tasbih_repository.dart` | SharedPreferences o'qish/yozish, debounce, chegara himoyasi |
| `lib/state/tasbih_controller.dart` | Biznes logika, ikkita `ValueNotifier` |
| `lib/theme/app_theme.dart` | `AppColors` tokenlari + `AppTheme.of()` |
| `lib/screens/light_screen.dart` | Yorug' ekran (← `first_theme.dart`) |
| `lib/screens/dark_screen.dart` | Qorong'i ekran (← `dark_theme.dart`) |
| `lib/widgets/counter_display.dart` | "current/count" matni (← `present.dart`) |
| `lib/widgets/total_badge.dart` | "Жами: N" (← `all.dart`) |
| `lib/widgets/dhikr_label.dart` | Zikr matni + dialog ochish (← `listText.dart`) |
| `lib/widgets/tasbih_button.dart` | Aylanadigan tugma (← `buttons.dart` + `rotation.dart`) |
| `lib/widgets/dhikr_picker_dialog.dart` | Zikr tanlash dialogi (← `main.dart:161-221`) |
| `test/golden/golden_helper.dart` | Font yuklash + rasm precache yordamchilari |
| `test/golden/screens_golden_test.dart` | Golden testlar |
| `test/data/tasbih_repository_test.dart` | Repository unit testlari |
| `test/state/tasbih_controller_test.dart` | Controller unit testlari |
| `test/widgets/interaction_test.dart` | Widget o'zaro ta'sir testlari |
| `android/settings.gradle.kts` | Plugin management, AGP/Kotlin versiyalari |
| `android/build.gradle.kts` | Root build konfiguratsiyasi |
| `android/app/build.gradle.kts` | App moduli, signing, R8 |
| `android/app/proguard-rules.pro` | R8 saqlash qoidalari |

### O'zgartiriladi

| Fayl | O'zgarish |
|---|---|
| `pubspec.yaml` | SDK constraint, dependency joylari va versiyalari |
| `lib/main.dart` | To'liq qayta yoziladi — faqat entry point bo'lib qoladi |
| `android/app/src/main/AndroidManifest.xml` | `exported`, `applicationName`, `queries`, `package` olib tashlash |
| `android/gradle/wrapper/gradle-wrapper.properties` | Gradle 8.14 |
| `android/gradle.properties` | Jetifier o'chirish, heap |
| `android/key.properties` | `storeFile` nisbiy yo'lga |
| `analysis_options.yaml` | Qo'shimcha lint qoidalari |

### O'chiriladi

| Fayl/papka | Sabab |
|---|---|
| `lib/generated_plugin_registrant.dart` | Buzilgan generated artefakt (2 ta compile error) |
| `lib/widgets/rotation.dart` | Flutter'da `AnimatedRotation` bor |
| `lib/widgets/listText.dart`, `all.dart`, `buttons.dart`, `present.dart` | Ko'chiriladi |
| `lib/screens/first_theme.dart`, `dark_theme.dart` | Ko'chiriladi |
| `test/widget_test.dart` | `flutter create` shabloni, ilovaga aloqasi yo'q |
| `ios/`, `web/`, `macos/`, `windows/`, `linux/` | Android-only qaror |
| `android/settings.gradle`, `build.gradle`, `app/build.gradle` | `.kts` ga o'tadi |

---

## Task 1: Signing key backup va branch tayyorgarligi

**Files:**
- Modify: `android/key.properties` (faqat `storeFile` qatori)

**Interfaces:**
- Consumes: —
- Produces: ishlaydigan `key.properties` (nisbiy `storeFile`), tasdiqlangan backup

> **Bu taskni o'tkazib yuborish mumkin emas.** `key.jks` yo'qolsa, ilovani Play Store'da hech qachon yangilab bo'lmaydi.

- [ ] **Step 1: Keystore mavjudligini va o'qilishini tekshirish**

Run:
```bash
keytool -list -keystore android/app/key.jks -storepass "$(grep -E '^storePassword' android/key.properties | cut -d= -f2-)"
```

Expected: `Your keystore contains 1 entry` va `key0, ..., PrivateKeyEntry` qatori.
SHA-256 fingerprint `55:1A:AB:CA:6B:FC:1A:33:02:8C:39:50:3B:5F:7A:E3:D3:AF:1B:47:30:32:BA:DB:CB:CC:1C:3E:6C:53:EB:03` bo'lishi kerak.

Agar bu buyruq xato bersa — **to'xtang** va foydalanuvchiga xabar bering. Keyingi hech qanday qadam bajarilmaydi.

- [ ] **Step 2: Backup qilinganini foydalanuvchidan tasdiqlash**

Foydalanuvchidan `android/app/key.jks` va `android/key.properties` fayllarini shifrlangan joyga (parol menejeri yoki shifrlangan disk) nusxalaganini **so'rang va javobini kuting**. Bu fayllar git'da yo'q va faqat shu kompyuterda mavjud.

Tasdiq olinmaguncha keyingi qadamga o'tilmaydi.

- [ ] **Step 3: `storeFile` yo'lini tuzatish**

`android/key.properties` da hozir Linux yo'li turibdi:
```properties
storeFile=/home/jaloliddin/flutter_projects/tasbih/android/app/key.jks
```

Uni nisbiy yo'lga o'zgartiring (`app/build.gradle.kts` dagi `file()` `android/app/` ga nisbatan hal qiladi):
```properties
storeFile=key.jks
```

Boshqa qatorlarga (`keyAlias`, `keyPassword`, `storePassword`) **tegilmaydi**.

- [ ] **Step 4: Yo'l to'g'riligini tekshirish**

Run:
```bash
test -f "android/app/$(grep -E '^storeFile' android/key.properties | cut -d= -f2-)" && echo "OK: keystore topildi" || echo "XATO: yo'l noto'g'ri"
```

Expected: `OK: keystore topildi`

- [ ] **Step 5: Branch holatini tekshirish**

Run:
```bash
git branch --show-current
```

Expected: `chore/modernization-2026`

`key.properties` git'da kuzatilmaydi (`.gitignore` da), shuning uchun bu taskda commit yo'q.

---

## Task 2: `stable` kanalga o'tish va toolchain matritsasini qayta tekshirish

**Files:**
- Modify: `pubspec.yaml` (`environment.sdk`)

**Interfaces:**
- Consumes: —
- Produces: `docs/superpowers/plans/toolchain-verified.md` — keyingi Android tasklari shu jadvalga tayanadi

Spec'dagi versiya jadvali Flutter `3.47.0-0.3.pre` (**main** kanali) dan olingan. `stable` da ular boshqacha bo'lishi mumkin. Bu task ularni qayta aniqlaydi.

- [ ] **Step 1: Hozirgi kanalni yozib olish**

Run:
```bash
flutter --version
```

Natijani eslab qoling (qaytish kerak bo'lsa kerak bo'ladi).

- [ ] **Step 2: `stable` kanalga o'tish**

Run:
```bash
flutter channel stable && flutter upgrade
```

Expected: yakunda `flutter --version` da `channel stable` ko'rinadi. Bu bir necha daqiqa oladi.

- [ ] **Step 3: Dart SDK versiyasini aniqlash**

Run:
```bash
dart --version
```

Chiqishdan aniq versiyani oling (masalan `3.9.2`).

- [ ] **Step 4: `pubspec.yaml` SDK constraint'ini yangilash**

Hozirgi qator Dart 3'ni butunlay bloklaydi:
```yaml
environment:
  sdk: ">=2.12.0 <3.0.0"
```

3-qadamda olingan versiyaning **major.minor** qismidan caret constraint yozing. Agar `dart --version` `3.9.2` desa:
```yaml
environment:
  sdk: ^3.9.0
```

- [ ] **Step 5: Yangi toolchain qiymatlarini stable shablonidan olish**

Run:
```bash
FL=$(grep '^flutter.sdk' android/local.properties | cut -d= -f2)
grep -E "val (compileSdk|minSdk|targetSdk|ndk)Version" "$FL/packages/flutter_tools/gradle/src/main/kotlin/FlutterPluginConstants.kt"
```

Expected: `compileSdkVersion`, `minSdkVersion`, `targetSdkVersion`, `ndkVersion` qiymatlari.

Run:
```bash
SP=$(mktemp -d) && cd "$SP" && flutter create --platforms=android --org uz.iportal probe >/dev/null 2>&1
grep -E 'com.android.application|kotlin.android' probe/android/settings.gradle.kts
grep distributionUrl probe/android/gradle/wrapper/gradle-wrapper.properties
cat probe/android/gradle.properties
echo "SCRATCH=$SP"
```

Expected: AGP versiyasi, Kotlin versiyasi, Gradle distribution URL, `gradle.properties` mazmuni.

- [ ] **Step 6: Tekshirilgan qiymatlarni yozib qo'yish**

`docs/superpowers/plans/toolchain-verified.md` faylini yarating. 5-qadamdagi **haqiqiy** qiymatlarni yozing (quyidagilar main kanalidagi qiymatlar — ular bilan solishtiring, farq bo'lsa haqiqiysini yozing):

> **Bajarilgan (2026-08-01).** O'lchash natijasi: Gradle **9.1.0**, AGP **9.0.1**, Kotlin **2.3.20** — ya'ni quyidagi shablondagi uchta raqam noto'g'ri chiqdi. Qolganlari to'g'ri edi. Haqiqiy fayl `docs/superpowers/plans/toolchain-verified.md` da; quyidagisi tarixiy shablon sifatida qoldirilgan.

```markdown
# Tekshirilgan toolchain qiymatlari

Manba: `flutter create` shabloni + `FlutterPluginConstants.kt`, stable kanal.
Sana: <bugungi sana>
Flutter: <flutter --version chiqishidagi versiya>
Dart: <dart --version chiqishidagi versiya>

| Komponent | Qiymat |
|---|---|
| Gradle | 8.14 |
| AGP | 8.11.1 |
| Kotlin | 2.2.20 |
| Java | 17 |
| compileSdk | 36 |
| minSdk | 24 |
| targetSdk | 36 |
| ndkVersion | 28.2.13676358 |

Task 6 va Task 7 aynan shu qiymatlardan foydalanadi.
```

- [ ] **Step 7: Dependency'lar hali ham yechilishini tekshirish**

Run:
```bash
flutter pub get
```

Expected: `Got dependencies!` yoki `Changed N dependencies!`. Xato bo'lsa — SDK constraint'ni 3-qadamdagi versiyaga moslang.

- [ ] **Step 8: Commit**

```bash
git add pubspec.yaml pubspec.lock docs/superpowers/plans/toolchain-verified.md
git commit -m "chore: switch to stable channel and unblock Dart 3

environment.sdk was >=2.12.0 <3.0.0, which blocks Dart 3 entirely.
Records the verified Gradle/AGP/Kotlin/SDK matrix from the stable
template for the Android tasks that follow."
```

---

## Task 3: Kompilyatsiyani tiklash va Material 2 ko'rinishini qulflash

**Files:**
- Delete: `lib/generated_plugin_registrant.dart`
- Modify: `lib/main.dart:226-238` (`ThemeData` bloki)
- Modify: `pubspec.yaml` (dependency joylari)

**Interfaces:**
- Consumes: —
- Produces: kompilyatsiya bo'ladigan ilova, Material 2 ko'rinishida — Task 4 golden baseline shundan oladi

> **Bu taskda faqat kompilyatsiya tuzatiladi.** Arxitektura, assetlar, Android — hech biriga tegilmaydi. Sabab: Task 4 baseline'i iloji boricha asl ilovaga yaqin bo'lishi kerak.

- [ ] **Step 1: Hozirgi xatolarni tasdiqlash**

Run:
```bash
flutter analyze
```

Expected: 3 ta `error` — `bodyText2` (`lib/main.dart:234`), `vibration_web` URI (`lib/generated_plugin_registrant.dart:10`), `VibrationWebPlugin` (`:17`).

- [ ] **Step 2: Buzilgan generated faylni o'chirish**

Bu fayl git'da **kuzatilmaydi** — u `.gitignore:35` da. Shuning uchun `git rm` emas, oddiy `rm` ishlatiladi (`git rm` "did not match any file(s) known to git" xatosi bilan yiqiladi).

Run:
```bash
rm lib/generated_plugin_registrant.dart
```

Fayl 2021-yildagi web build'dan qolgan. Zamonaviy Flutter plugin registratsiyasini o'zi generatsiya qiladi va uni `lib/` ichida saqlamaydi. Uni hech qanday kod import qilmaydi — lekin u `lib/` ichida bo'lgani uchun `flutter analyze` uni baribir tekshiradi va shundan ikkita error kelib chiqadi.

O'chirilgani commit'da ko'rinmaydi (fayl kuzatilmagan) — bu normal.

- [ ] **Step 3: `pubspec.yaml` dependency joylarini tuzatish**

`vibration` runtime dependency, lekin `dev_dependencies` da turibdi. `animated_rotation` esa umuman ishlatilmaydi.

`dependencies` blokini quyidagicha qiling:
```yaml
dependencies:
  flutter:
    sdk: flutter

  cupertino_icons: ^1.0.9
  shared_preferences: ^2.5.5
  vibration: ^3.2.0
```

`dev_dependencies` blokini quyidagicha qiling:
```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter

  flutter_lints: ^6.0.0
```

`animated_rotation` butunlay olib tashlanadi — kod `lib/widgets/rotation.dart` dagi lokal nusxadan foydalanadi, paketdan emas.

- [ ] **Step 4: Dependency'larni o'rnatish**

Run:
```bash
flutter pub get
```

Expected: `vibration 3.2.0` va `shared_preferences 2.5.5` yechiladi.

- [ ] **Step 5: `ThemeData` ni tuzatish va Material 2 ni qulflash**

`lib/main.dart:228-238` dagi `theme:` blokini toping:

```dart
      theme: ThemeData(
        fontFamily: 'Andika',
        primaryColor: const Color.fromRGBO(2, 25, 69, 1),
        scaffoldBackgroundColor:
            widget.isDark ? Colors.black : const Color.fromRGBO(2, 25, 69, 1),
        textTheme: const TextTheme(
          bodyText2: TextStyle(
            color: Color.fromRGBO(224, 191, 94, 1),
          ),
        ),
      ),
```

Uni quyidagiga almashtiring:

```dart
      theme: ThemeData(
        // Ilova 2021-yilda Material 2 da qurilgan. Zamonaviy Flutter'da
        // useMaterial3 default `true` — u AppBar sarlavha uslubi, elevation,
        // surface tint va typography'ni o'zgartiradi. Play'dagi versiya bilan
        // bir xil ko'rinish uchun M2 aniq qulflanadi.
        useMaterial3: false,
        fontFamily: 'Andika',
        primaryColor: const Color.fromRGBO(2, 25, 69, 1),
        scaffoldBackgroundColor:
            widget.isDark ? Colors.black : const Color.fromRGBO(2, 25, 69, 1),
        textTheme: const TextTheme(
          // `bodyText2` Material 3 da `bodyMedium` deb qayta nomlangan.
          bodyMedium: TextStyle(
            color: Color.fromRGBO(224, 191, 94, 1),
          ),
        ),
      ),
```

- [ ] **Step 6: `build()` dagi cheksiz siklni sindirish**

`getValues()` `build()` dan chaqirilmoqda va ichida `setState()` bor:
`build()` → `getValues()` → `await` → `setState()` → `build()` → … Ilova har frame'da diskdan o'qiydi.

Bu Task 4 uchun **majburiy**: widget testda `pumpAndSettle()` hech qachon tugamaydi, chunki har build yangi frame rejalashtiradi.

`lib/main.dart` da `_MyAppState` sinfining boshiga `initState` qo'shing:

```dart
class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    getValues();
  }

  getValues() async {
```

`getValues()` ichidagi `setState` dan oldin guard qo'shing:

```dart
  getValues() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    setState(() {
```

Va `build()` dan chaqiruvni olib tashlang:

```dart
  @override
  Widget build(BuildContext context) {
    getValues();          // ← BU QATOR O'CHIRILADI
    return MaterialApp(
```

Boshqa hech narsa o'zgartirilmaydi. Bu sinf Task 14 da butunlay almashtiriladi — bu yerdagi maqsad faqat ilovani deterministik va test qilinadigan qilish.

- [ ] **Step 7: Analyze toza ekanini tekshirish**

Run:
```bash
flutter analyze
```

Expected: `error` yo'q. Qolgan `info`/`warning` lar (masalan `must_be_immutable`, `withOpacity`, `file_names`) Task 8–14 da yo'qoladi. Bu taskda ularga tegilmaydi.

- [ ] **Step 8: Ilova qurilmada ishga tushishini tekshirish**

Run:
```bash
flutter devices
```

Ulangan Android qurilma yoki emulyator bo'lsa:
```bash
flutter run --debug
```

Expected: ilova ochiladi, tugma bosilganda hisoblagich oshadi.

> Agar Android build Gradle xatosi bilan yiqilsa — bu kutilgan holat (Gradle 6.7 / AGP 4.1 hali eski). Bu qadamni o'tkazib yuboring; Task 6 dan keyin qayta urinasiz. Dart tomonining kompilyatsiyasi 7-qadamda allaqachon tasdiqlangan.

- [ ] **Step 9: Commit**

Ishchi katalogda `lib/main.dart` ning commit qilinmagan o'zgarishi bor (3 ta `print()` o'chirilgan). U ham shu commit'ga kiradi — bu to'g'ri, `avoid_print` lint'i shu bilan yopiladi.

```bash
git add lib/main.dart pubspec.yaml pubspec.lock
git commit -m "fix: restore compilation on modern Flutter

- delete lib/generated_plugin_registrant.dart, a stale 2021 web build
  artifact that referenced vibration_web (2 compile errors)
- TextTheme.bodyText2 -> bodyMedium (Material 3 rename)
- pin useMaterial3: false so the app keeps the Material 2 look the
  published version has; modern Flutter defaults it to true
- move getValues() out of build() into initState(): calling it from
  build() with a setState() inside made every frame reload from disk
  and reschedule another frame, so the app never settled
- move vibration to dependencies (it is a runtime package), drop the
  unused animated_rotation, update shared_preferences and flutter_lints"
```

---

## Task 4: Golden test harness va baseline

**Files:**
- Create: `test/golden/golden_helper.dart`
- Create: `test/golden/screens_golden_test.dart`
- Create: `test/golden/goldens/*.png` (generatsiya qilinadi)
- Delete: `test/widget_test.dart`

**Interfaces:**
- Consumes: `MyApp` (`lib/main.dart`) — hozircha eski struktura, lekin Task 3 Step 6 dan keyin `pumpAndSettle()` bilan barqaror
- Produces:
  - `const Size kGoldenSurfaceSize`
  - `Future<void> loadAndikaFont()`
  - `Future<void> precacheAppImages(WidgetTester tester)`
  - `Future<void> prepareSurface(WidgetTester tester)`
  - `test/golden/goldens/{light_screen,light_screen_long_dhikr,dark_screen,dhikr_picker_dialog}.png` — Task 14 va Task 15 shularni qayta ishlatadi

> **Diqqat:** eski `getValues()` **oltita** kalitni `!` bilan o'qiydi — `isDarkToSave`, `currentToSave`, `allToSave`, `textCountToSave`, `textCountAllToSave` va `countToSave`. Quyidagi mock'larda oltalasi ham berilgan; birortasi tushib qolsa test null assertion bilan crash qiladi.

> Bu taskning maqsadi — refactor'dan **oldin** ko'rinishni muzlatib qo'yish. Task 14 shu golden'larni o'zgartirmasdan o'tishi shart.

- [ ] **Step 1: Soxta testni o'chirish**

Run:
```bash
git rm test/widget_test.dart
```

Bu `flutter create` shabloni: `MyApp()` ni pump qilib `Icons.add` ni qidiradi. Ilovada bunday ikonka yo'q, ya'ni test hech qachon o'tmagan.

- [ ] **Step 2: Golden yordamchisini yozish**

Create `test/golden/golden_helper.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Golden testlar uchun barqaror ekran o'lchami.
///
/// Bu qiymat hech qachon o'zgartirilmaydi — o'zgartirilsa barcha golden
/// fayllar yaroqsiz bo'ladi va "UI o'zgarmadi" tekshiruvi ma'nosini yo'qotadi.
const Size kGoldenSurfaceSize = Size(1080, 2400);

/// Andika shriftini test muhitiga yuklaydi.
///
/// `flutter test` maxsus shriftlarni avtomatik yuklamaydi — yuklanmasa matn
/// fallback shrift bilan chiziladi va golden'lar haqiqiy ilovaga mos kelmaydi.
Future<void> loadAndikaFont() async {
  final FontLoader loader = FontLoader('Andika')
    ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'));
  await loader.load();
}

/// Ilova rasmlarini test rasm keshiga oldindan yuklaydi.
///
/// Bu bo'lmasa `Image.asset` va `DecorationImage` golden olinayotgan paytda
/// hali bo'sh bo'ladi va rasm o'rniga bo'sh joy chiqadi.
Future<void> precacheAppImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final AssetImage provider in <AssetImage>[
      const AssetImage('assets/images/background.png'),
      const AssetImage('assets/images/image.png'),
    ]) {
      final ImageStream stream = provider.resolve(ImageConfiguration.empty);
      final Completer<void> completer = Completer<void>();
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (ImageInfo info, bool synchronousCall) {
          if (!completer.isCompleted) {
            completer.complete();
          }
          stream.removeListener(listener);
        },
        onError: (Object error, StackTrace? stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
          stream.removeListener(listener);
        },
      );
      stream.addListener(listener);
      await completer.future;
    }
  });
}

/// Golden olish uchun barqaror surface tayyorlaydi.
Future<void> prepareSurface(WidgetTester tester) async {
  tester.view.physicalSize = kGoldenSurfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
```

- [ ] **Step 3: Golden testlarini yozish**

Create `test/golden/screens_golden_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/main.dart';

import 'golden_helper.dart';

void main() {
  setUpAll(loadAndikaFont);

  testWidgets('yorug\' ekran ko\'rinishi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': false,
      'currentToSave': 7,
      'allToSave': 1234,
      'textCountToSave': 0,
      'textCountAllToSave': 7,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/light_screen.png'),
    );
  });

  testWidgets('uzun zikr matni (14px shrift) ko\'rinishi',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': false,
      'currentToSave': 0,
      'allToSave': 99,
      'textCountToSave': 3,
      'textCountAllToSave': 0,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/light_screen_long_dhikr.png'),
    );
  });

  testWidgets('qorong\'i ekran ko\'rinishi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': true,
      'currentToSave': 0,
      'allToSave': 1234,
      'textCountToSave': 0,
      'textCountAllToSave': 0,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dark_screen.png'),
    );
  });

  testWidgets('zikr tanlash dialogi ko\'rinishi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': false,
      'currentToSave': 0,
      'allToSave': 0,
      'textCountToSave': 0,
      'textCountAllToSave': 0,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Субҳааналлоҳ'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dhikr_picker_dialog.png'),
    );
  });
}
```

- [ ] **Step 4: Testni golden'siz ishga tushirib, muvaffaqiyatsizlikni ko'rish**

Run:
```bash
flutter test test/golden/screens_golden_test.dart
```

Expected: FAIL — `Golden file ... does not exist`. Bu to'g'ri: hali baseline yo'q.

- [ ] **Step 5: Baseline golden'larni generatsiya qilish**

Run:
```bash
flutter test --update-goldens test/golden/screens_golden_test.dart
```

Expected: `All tests passed!` va `test/golden/goldens/` da 4 ta PNG paydo bo'ladi.

- [ ] **Step 6: Golden'larni ko'z bilan tekshirish**

Run:
```bash
ls -la test/golden/goldens/
```

Har bir PNG'ni oching va tekshiring:
- Fon rasmi ko'rinadi (bo'sh emas)
- Oltin mandala ko'rinadi
- Kirill matn to'g'ri chiziladi (kvadratchalar emas)
- Hisoblagich, "Жами:" matni o'qiladi

Agar rasm bo'sh yoki matn kvadratcha bo'lsa — `precacheAppImages` yoki `loadAndikaFont` ishlamayapti. Golden'larni o'chirib, sababni tuzatib, 5-qadamni qayta bajaring.

- [ ] **Step 7: Testlar barqaror ekanini tekshirish (ikki marta)**

Run:
```bash
flutter test test/golden/screens_golden_test.dart && flutter test test/golden/screens_golden_test.dart
```

Expected: ikkalasida ham `All tests passed!`. Agar ikkinchisi yiqilsa — testlar deterministik emas, davom etilmaydi.

- [ ] **Step 8: Commit**

```bash
git add test/
git commit -m "test: capture golden baseline before the refactor

Freezes the current appearance in 4 goldens (light, long-dhikr,
dark, dialog) so the architecture refactor can be proven not to
change any pixel. Loads the Andika font and precaches both image
assets, without which goldens render blank text and blank images.

Also removes test/widget_test.dart, the flutter create template
that looked for an Icons.add this app never had."
```

---

## Task 5: Android bo'lmagan platformalarni olib tashlash

**Files:**
- Delete: `ios/`, `web/`, `macos/`, `windows/`, `linux/`

**Interfaces:**
- Consumes: —
- Produces: faqat Android platformasi qolgan loyiha

- [ ] **Step 1: Platformalarni o'chirish**

Run:
```bash
git rm -r --ignore-unmatch ios web macos windows linux
rm -rf ios web macos windows linux
```

- [ ] **Step 2: Faqat Android qolganini tekshirish**

Run:
```bash
ls -d android ios web macos windows linux 2>/dev/null
```

Expected: faqat `android`.

- [ ] **Step 3: Dart testlar hali ishlashini tekshirish**

Run:
```bash
flutter pub get && flutter test
```

Expected: `All tests passed!` (4 ta golden) — golden testlar host'da ishlaydi, platformaga bog'liq emas.

`pub get` `.dart_tool/flutter_build/dart_plugin_registrant.dart` ni qayta yozadi, shuning uchun bu qadam shunchaki formallik emas — platformalar o'chirilgandan keyin haqiqiy smoke test.

> ⚠️ **`pubspec.lock` dagi `win32` / `ffi` pinlarini BEKOR QILMANG.** Task 4 da ular `5.0.3 → 5.15.0` va `2.0.1 → 2.2.0` ga ko'tarilgan, chunki `win32 5.0.3` Dart 3.12 da kompilyatsiya bo'lmaydi (`UnmodifiableUint8ListView` olib tashlangan).
>
> Ular `windows/` papkasi tufayli emas, quyidagi zanjir orqali keladi:
>
> ```
> lib/main.dart → package:vibration → vibration_platform_interface
>   → device_info_plus (shartsiz import)
>   → device_info_plus_windows.dart (faqat `dart.library.js_interop` da ajraladi)
>   → ffi + win32
> ```
>
> Ya'ni ular **Android kompilyatsiya grafigida ham bor**. `windows/` ni o'chirish ularni yo'qotmaydi va pin baribir kerak. Agar `pub get` ularni pastga tushirsa yoki `flutter test` `UnmodifiableUint8ListView` xatosi bersa — **to'xtang** va hisobotda qayd eting.

- [ ] **Step 4: Commit**

```bash
git add -A ios web macos windows linux 2>/dev/null; git add -u
git commit -m "chore: drop non-Android platforms

The app ships only on Google Play as uz.iportal.tasbih01.tasbih.
The ios/macos/web/windows/linux folders were untouched flutter create
scaffolding from 2021 and were the source of the Swift Package Manager
warnings on every pub get. They can be regenerated with
flutter create --platforms=<name> . if ever needed."
```

---

## Task 6: Android Gradle'ni Kotlin DSL'ga ko'chirish

**Files:**
- Create: `android/settings.gradle.kts`
- Create: `android/build.gradle.kts`
- Create: `android/app/build.gradle.kts`
- Create: `android/app/proguard-rules.pro`
- Delete: `android/settings.gradle`, `android/build.gradle`, `android/app/build.gradle`
- Modify: `android/gradle/wrapper/gradle-wrapper.properties`
- Modify: `android/gradle.properties`

**Interfaces:**
- Consumes: `docs/superpowers/plans/toolchain-verified.md` (Task 2)
- Produces: qurilmada ishlaydigan Android build; `namespace` va `applicationId` = `uz.iportal.tasbih01.tasbih`

> Quyidagi qiymatlar **stable kanalda o'lchangan** (`docs/superpowers/plans/toolchain-verified.md`, Flutter 3.44.8). Ular spec'dagi AGP 8 jadvalidan farq qiladi — spec eskirgan main kanalidan olingan edi. Shubha bo'lsa `flutter create` shabloni bilan solishtiring, spec bilan emas.

- [ ] **Step 1: Gradle wrapper versiyasini yangilash**

`android/gradle/wrapper/gradle-wrapper.properties` ni to'liq almashtiring:

```properties
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-9.1.0-all.zip
```

- [ ] **Step 2: `gradle.properties` ni yangilash**

`android/gradle.properties` ni to'liq almashtiring:

```properties
org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
android.useAndroidX=true
# This newDsl flag was added by the Flutter template
android.newDsl=false
# This builtInKotlin flag was added by the Flutter template
android.builtInKotlin=false
```

Oxirgi ikkita flag — **opt-out**. Ularsiz loyiha AGP 9 ning yangi DSL'iga va built-in Kotlin'iga o'tib ketadi; Flutter shabloni buni qilmaydi, shuning uchun biz ham qilmaymiz.

`android.enableJetifier=true` **olib tashlandi** — u AGP 9 da butunlay yo'q qilingan va shablonda ham mavjud emas. (U har bir dependency'ning bytecode'ini support-library'dan AndroidX'ga qayta yozardi va build'ni sekinlashtirardi.)

- [ ] **Step 3: `settings.gradle.kts` yaratish**

Create `android/settings.gradle.kts`:

```kotlin
pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.0.1" apply false
    id("org.jetbrains.kotlin.android") version "2.3.20" apply false
}

include(":app")
```

- [ ] **Step 4: Root `build.gradle.kts` yaratish**

Create `android/build.gradle.kts`:

```kotlin
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
```

- [ ] **Step 5: App `build.gradle.kts` yaratish**

Create `android/app/build.gradle.kts`:

```kotlin
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // Flutter Gradle Plugin Android plugin'idan keyin qo'llanishi shart.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    // AGP 8 da manifest'dagi `package` atributi olib tashlangan; u shu yerga ko'chdi.
    namespace = "uz.iportal.tasbih01.tasbih"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // O'ZGARTIRILMAYDI: Play Store yangilanishni shu ID bo'yicha bog'laydi.
        applicationId = "uz.iportal.tasbih01.tasbih"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            // DIQQAT — bu ikki chaqiruv turli bazaga nisbatan hal bo'ladi va
            // ularni "izchillik uchun" bir xil qilish signing'ni buzadi:
            //   file("key.jks")                  -> android/app/key.jks   (:app moduli)
            //   rootProject.file("key.properties") -> android/key.properties
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    // AGP 9 / Kotlin 2.x da `kotlinOptions { jvmTarget = ... }` olib tashlangan.
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
```

> **AGP 9 ogohlantirishi:** `isMinifyEnabled` va `isShrinkResources` — eski DSL nomlari. Loyiha `android.newDsl=false` bilan eski DSL'da qoladi, shuning uchun ular ishlashi kerak. Agar Gradle bu nomlarni tanimasa, **taxmin qilmang** — `flutter create` shabloni va AGP 9 hujjatlaridan haqiqiy nomni toping va hisobotda qayd eting.

- [ ] **Step 6: ProGuard qoidalarini yaratish**

Create `android/app/proguard-rules.pro`:

```proguard
# Flutter engine embedding. R8 bularni ishlatilmagan deb hisoblaydi, chunki
# ular faqat native koddan chaqiriladi.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# vibration plugin — platform channel orqali reflection bilan chaqiriladi.
-keep class com.benjaminabel.vibration.** { *; }

# device_info_plus — vibration 3.x uni vibration_platform_interface orqali
# tortadi. To'g'ridan-to'g'ri ishlatilmasa ham, plugin registrant uni ro'yxatga
# oladi va u ham platform channel orqali chaqiriladi.
-keep class dev.fluttercommunity.plus.device_info.** { *; }
```

> `device_info_plus` bu loyihaga `pubspec.yaml` orqali emas, `vibration 3.2.0` ning tranzitiv bog'liqligi sifatida kirgan. Uni tekshirish: `flutter pub deps --style=compact | grep device_info`.

- [ ] **Step 7: Eski Groovy fayllarni o'chirish**

`android/app/build.gradle` da commit qilinmagan o'zgarish bor — release `signingConfigs` bloki. Shuning uchun oddiy `git rm` uni rad etadi ("the following file has local modifications"). `-f` kerak.

**Buni bajarishdan oldin tekshiring:** 5-qadamdagi `app/build.gradle.kts` da `signingConfigs { create("release") { ... } }` bloki bor va u `keyAlias`, `keyPassword`, `storeFile`, `storePassword` ni `key.properties` dan o'qiydi. Ya'ni o'chirilayotgan mazmun yangi faylga allaqachon ko'chirilgan. Agar ko'chirilmagan bo'lsa — **to'xtang**, avval 5-qadamni tugating: `-f` bilan o'chirsangiz o'sha ish yo'qoladi.

Run:
```bash
git rm -f android/settings.gradle android/build.gradle android/app/build.gradle
```

- [ ] **Step 8: Gradle konfiguratsiyasini qurilmasiz tekshirish**

Bu taskda **golden gate yo'q** — golden testlar butunlay host'da ishlaydi va Gradle'ga umuman tegmaydi, ya'ni `flutter test` bu yerda hech narsani isbotlamaydi. `flutter build` esa taqiqlangan. Shuning uchun avval artefakt yaratmaydigan Gradle tekshiruvlari:

```bash
cd android && ./gradlew :app:tasks --no-daemon 2>&1 | tail -20
```

Expected: Gradle 9.1.0 yuklab olinadi (birinchi marta bir necha daqiqa), so'ng task ro'yxati chiqadi. Bu plugin resolution ishlaganini isbotlaydi — `pluginManagement`, AGP, Kotlin va Flutter Gradle Plugin hammasi yechildi.

```bash
cd android && ./gradlew :app:signingReport --no-daemon 2>&1 | tail -25
```

Expected: `Variant: release`, `Config: release`, va `Store: /Users/.../android/app/key.jks` bilan SHA-256 `55:1A:AB:CA:6B:FC:1A:33:...`.

Bu **eng muhim tekshiruv**: agar `storeFile` yo'li noto'g'ri ko'chirilgan bo'lsa (`file()` o'rniga `rootProject.file()`), release variant `key.jks` ni topa olmaydi va bu yerda darhol ko'rinadi — Play'ga yuklaganda emas.

Agar release config debug keystore'ni ko'rsatsa yoki `Store: null` bo'lsa — **to'xtang**, `signingConfigs` bloki noto'g'ri.

- [ ] **Step 9: Debug build va qurilmada ishga tushirish**

Run:
```bash
flutter devices
```

Ulangan Android qurilma/emulyator bilan:
```bash
flutter run --debug
```

Expected: Gradle 8.14 yuklab olinadi (birinchi marta bir necha daqiqa), so'ng ilova ochiladi. Tugma bosilganda hisoblagich oshadi, vibratsiya ishlaydi, theme almashadi.

Agar `Namespace not specified` yoki `package attribute` xatosi chiqsa — Task 7 hali bajarilmagan; 7-taskni bajarib qaytib keling.

- [ ] **Step 10: Release build R8 bilan ishlashini tekshirish**

Run:
```bash
flutter run --release
```

Expected: ilova ochiladi va **barcha funksiyalar ishlaydi** — ayniqsa vibratsiya va SharedPreferences saqlash. R8 noto'g'ri sinfni o'chirsa, aynan shular buziladi.

Ilovada qo'lda tekshiring: tugmani 3 marta bosing → ilovani yoping → qayta oching → hisob saqlanganini ko'ring.

> Agar Android qurilma/emulyator mavjud bo'lmasa, 9 va 10-qadamlar o'tkazib yuboriladi va hisobotda shunday qayd etiladi. 8-qadam (`:app:tasks` + `:app:signingReport`) bu holatda yagona qabul signali bo'lib qoladi — u qurilmasiz ham konfiguratsiya to'g'riligini isbotlaydi.

- [ ] **Step 11: Commit**

```bash
git add android/
git commit -m "chore(android): migrate Gradle to Kotlin DSL and modern toolchain

Gradle 6.7 -> 9.1.0, AGP 4.1.0 -> 9.0.1, Kotlin 1.5.0 -> 2.3.20,
Java 8 -> 17, compileSdk 31 -> 36, targetSdk 30 -> 36, minSdk 16 -> 24.
targetSdk 30 is below the Play Store floor, so the app could not be
updated at all before this.

Versions come from the stable-channel flutter create template, not from
the design spec: the spec's AGP 8 table was measured on a main-channel
checkout four months older than current stable.

namespace moves to build.gradle.kts (AGP 8 removed the manifest
package attribute). applicationId is unchanged so Play still treats
this as an update.

Drops android.enableJetifier: no dependency uses the old support
library, so it only slowed every build down.

Enables R8 with resource shrinking, with keep rules for the Flutter
embedding and the vibration plugin, both reached only via native code."
```

---

## Task 7: AndroidManifest modernizatsiyasi

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `android/app/src/debug/AndroidManifest.xml`
- Modify: `android/app/src/profile/AndroidManifest.xml`

**Interfaces:**
- Consumes: `namespace` (Task 6)
- Produces: targetSdk 36 bilan mos manifest — **ilova shu taskgacha umuman build bo'lmaydi**

> **Uchchala manifestda ham `package=` bor.** AGP 8+ bu atributni **har bir source-set manifestida** rad etadi, faqat `main` da emas. Faqat `main` ni tuzatsangiz, debug va profile build'lar baribir yiqiladi.
>
> Tekshirish:
> ```bash
> find android -name "AndroidManifest.xml" -exec grep -l 'package=' {} \;
> ```
> Task oxirida bu buyruq **hech narsa qaytarmasligi** kerak.

> **Task 6 ning yashil natijasi bu yerni qamramaydi.** `:app:tasks` va `:app:signingReport` — konfiguratsiya vaqtidagi tasklar, ular manifest merger'ni umuman ishga tushirmaydi. Hozir `targetSdk` 36 ga yechiladi, launcher activity'da `<intent-filter>` bor va `android:exported` yo'q — ya'ni merger xato beradi va **ilova hozir qurilmaydi**. Task 7 aynan shu blokerni ochadi.

- [ ] **Step 1: Asosiy manifestni to'liq almashtirish**

`android/app/src/main/AndroidManifest.xml` ni quyidagiga almashtiring:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.VIBRATE"/>
    <application
        android:label="tasbih"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <!-- Android jarayoni ishga tushishi bilan qo'llaniladigan tema.
                 Flutter UI yuklanguncha ko'rinadi, keyin Flutter UI ortidagi
                 oyna foni bo'lib qoladi. -->
            <meta-data
              android:name="io.flutter.embedding.android.NormalTheme"
              android:resource="@style/NormalTheme"
              />
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
        <!-- Quyidagi meta-data o'chirilmasin: Flutter tool
             GeneratedPluginRegistrant.java ni shu bo'yicha generatsiya qiladi. -->
        <meta-data
            android:name="flutterEmbedding"
            android:value="2" />
    </application>
    <!-- Matn qayta ishlay oladigan activity'larni so'rash uchun kerak:
         https://developer.android.com/training/package-visibility
         Flutter engine'dagi io.flutter.plugin.text.ProcessTextPlugin ishlatadi. -->
    <queries>
        <intent>
            <action android:name="android.intent.action.PROCESS_TEXT"/>
            <data android:mimeType="text/plain"/>
        </intent>
    </queries>
</manifest>
```

O'zgarishlar:
- `package="uz.iportal.tasbih01.tasbih"` **olib tashlandi** — AGP 8 buni qabul qilmaydi, `namespace` uni almashtirdi
- `android:exported="true"` **qo'shildi** — targetSdk 31+ da intent-filter'li komponent uchun majburiy, bo'lmasa build yiqiladi
- `android:name="${applicationName}"` **qo'shildi** — AGP bu placeholder'ni Flutter'ning `BaseApplicationNameHandler` orqali almashtiradi. Bu loyihada u `android.app.Application` ga yechiladi (`FlutterApplication` ga emas — u faqat maxsus holatlarda ishlatiladi)
- `android:taskAffinity=""` **qo'shildi**
- `<queries>` bloki **qo'shildi**
- `SplashScreenDrawable` meta-data **olib tashlandi** — deprecated, zamonaviy Flutter uni e'tiborsiz qoldiradi
- `VIBRATE` ruxsati **saqlandi** — `vibration` paketi uchun kerak

- [ ] **Step 2: `debug` va `profile` manifestlaridan `package=` ni olib tashlash**

Ikkalasi bir xil tuzilishga ega va faqat `<manifest>` tegidagi ikkinchi qator o'zgaradi.

`android/app/src/debug/AndroidManifest.xml` va `android/app/src/profile/AndroidManifest.xml` — **ikkalasida ham** quyidagi ikki qatorni:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="uz.iportal.tasbih01.tasbih">
```

bittasiga almashtiring:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
```

Fayllarning qolgan mazmuni (`INTERNET` ruxsati va izoh) **tegilmaydi** — u Flutter'ning hot reload uchun kerak.

Tekshiring:

```bash
find android -name "AndroidManifest.xml" -exec grep -l 'package=' {} \;
```

Expected: **bo'sh chiqish**. Birorta fayl qaytsa, u hali tuzatilmagan.

- [ ] **Step 3: `MainActivity` joyi to'g'riligini tekshirish**

Run:
```bash
cat android/app/src/main/kotlin/uz/iportal/tasbih01/tasbih/MainActivity.kt
```

Expected:
```kotlin
package uz.iportal.tasbih01.tasbih

import io.flutter.embedding.android.FlutterActivity

class MainActivity: FlutterActivity() {
}
```

`package` deklaratsiyasi `namespace` bilan mos bo'lishi shart.

- [ ] **Step 4: Manifest merge'ini qurilmasiz tekshirish**

Qurilma bo'lmasa ham manifest to'g'riligini isbotlash mumkin — AGP manifest'larni birlashtiradi va natijani faylga yozadi:

```bash
cd android && ./gradlew :app:processDebugMainManifest --no-daemon 2>&1 | tail -15
```

Expected: `BUILD SUCCESSFUL`. `android:exported` yetishmasa yoki `package` atributi qolgan bo'lsa, aynan shu yerda xato beradi.

So'ng birlashtirilgan natijani ko'ring. **Yo'lni aniq ko'rsating** — `find | head -1` ilova moduliniki o'rniga plugin kutubxonasining manifestini tanlab qo'yadi (loyihada 7 ta modul bor):

```bash
grep -E "exported|applicationName|queries|PROCESS_TEXT|package=" \
  build/app/intermediates/merged_manifest/debug/processDebugMainManifest/AndroidManifest.xml
```

Tekshiring: `android:exported="true"` bor, `<queries>` bloki bor.

> ⚠️ **Birlashtirilgan manifestda `package="uz.iportal.tasbih01.tasbih"` BO'LADI — bu to'g'ri.** AGP `package=` ni *manba* manifestlarida taqiqlaydi, lekin `namespace`/`applicationId` dan olib *natija* manifestiga o'zi yozadi — APK aynan shu shaklni talab qiladi. Ya'ni uning **mavjudligi** `applicationId` o'zgarmaganining ijobiy dalili. Taqiq faqat manba manifestlariga tegishli va u 2-qadamda tekshiriladi.

- [ ] **Step 5: Qurilmada tekshirish (qurilma mavjud bo'lsa)**

Run:
```bash
flutter devices
```

Android qurilma/emulyator ko'rinsa:
```bash
flutter run --debug
```
Expected: ilova ochiladi.

```bash
flutter run --release
```
Expected: ilova ochiladi, vibratsiya ishlaydi, hisob saqlanadi.

> Qurilma bo'lmasa bu qadam o'tkazib yuboriladi va hisobotda shunday qayd etiladi. 3-qadam bu holatda yagona qabul signali.

- [ ] **Step 6: Commit**

Uchchala manifest ham stage qilinadi — `debug` va `profile` ni tarixda tuzatilmagan holda qoldirish mumkin emas.

```bash
git add android/app/src/main/AndroidManifest.xml \
        android/app/src/debug/AndroidManifest.xml \
        android/app/src/profile/AndroidManifest.xml
git commit -m "chore(android): modernize manifest for targetSdk 36

- add android:exported (mandatory for targetSdk 31+, hard build error
  without it once targetSdk moved to 36)
- add android:name=\${applicationName} and android:taskAffinity
- add the PROCESS_TEXT <queries> block the Flutter engine needs
- drop the package attribute (AGP 8 replaced it with namespace)
- drop the deprecated SplashScreenDrawable meta-data
- keep the VIBRATE permission, still required by the vibration plugin"
```

---

## Task 8: Modellar — `Dhikr` va `TasbihSnapshot`

**Files:**
- Create: `lib/models/dhikr.dart`
- Create: `lib/models/tasbih_snapshot.dart`
- Create: `test/models/models_test.dart`

**Interfaces:**
- Consumes: —
- Produces:
  - `class Dhikr { const Dhikr({required int count, required String text}); final int count; final String text; }`
  - `abstract final class DhikrCatalog { static const List<Dhikr> all; }` — 4 element
  - `class TasbihSnapshot { const TasbihSnapshot({required bool isDark, required int current, required int total, required int dhikrIndex, required int cycleCount}); static const TasbihSnapshot initial; TasbihSnapshot copyWith({bool? isDark, int? current, int? total, int? dhikrIndex, int? cycleCount}); }`

- [ ] **Step 1: Failing testni yozish**

Create `test/models/models_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:tasbih/models/dhikr.dart';
import 'package:tasbih/models/tasbih_snapshot.dart';

void main() {
  group('DhikrCatalog', () {
    test('to\'rtta zikrdan iborat', () {
      expect(DhikrCatalog.all, hasLength(4));
    });

    test('takror sonlari 2021-yilgi qiymatlarda', () {
      expect(
        DhikrCatalog.all.map((Dhikr d) => d.count).toList(),
        <int>[33, 33, 33, 1],
      );
    });

    test('matnlar 2021-yilgi qiymatlarda', () {
      expect(DhikrCatalog.all[0].text, 'Субҳааналлоҳ');
      expect(DhikrCatalog.all[1].text, 'Алҳамдулиллааҳ');
      expect(DhikrCatalog.all[2].text, 'Аллоҳу Акбар');
      expect(
        DhikrCatalog.all[3].text,
        'Лаа илааҳа иллаллоҳу ваҳдаҳув лаа шарийка лаҳ, лаҳул мулку ва '
        'лаҳул ҳамду ва ҳува ъалаа кулли шайъин қодийр',
      );
    });
  });

  group('TasbihSnapshot', () {
    test('initial hamma hisoblagichni nolda boshlaydi', () {
      expect(TasbihSnapshot.initial.isDark, isFalse);
      expect(TasbihSnapshot.initial.current, 0);
      expect(TasbihSnapshot.initial.total, 0);
      expect(TasbihSnapshot.initial.dhikrIndex, 0);
      expect(TasbihSnapshot.initial.cycleCount, 0);
    });

    test('copyWith faqat berilgan maydonni o\'zgartiradi', () {
      const TasbihSnapshot base = TasbihSnapshot(
        isDark: false,
        current: 5,
        total: 100,
        dhikrIndex: 2,
        cycleCount: 5,
      );

      final TasbihSnapshot next = base.copyWith(current: 6);

      expect(next.current, 6);
      expect(next.isDark, base.isDark);
      expect(next.total, base.total);
      expect(next.dhikrIndex, base.dhikrIndex);
      expect(next.cycleCount, base.cycleCount);
    });

    test('bir xil qiymatli ikki snapshot teng', () {
      const TasbihSnapshot a = TasbihSnapshot(
        isDark: true,
        current: 1,
        total: 2,
        dhikrIndex: 3,
        cycleCount: 0,
      );
      const TasbihSnapshot b = TasbihSnapshot(
        isDark: true,
        current: 1,
        total: 2,
        dhikrIndex: 3,
        cycleCount: 0,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });
}
```

- [ ] **Step 2: Testni ishga tushirib, yiqilishini ko'rish**

Run:
```bash
flutter test test/models/models_test.dart
```

Expected: FAIL — `Target of URI doesn't exist: 'package:tasbih/models/dhikr.dart'`.

- [ ] **Step 3: `Dhikr` modelini yozish**

Create `lib/models/dhikr.dart`:

```dart
import 'package:flutter/foundation.dart';

/// Bitta zikr: ekranda ko'rsatiladigan matn va uning bir sikldagi takrori.
@immutable
class Dhikr {
  const Dhikr({required this.count, required this.text});

  /// Bir sikldagi takrorlanish soni (ekranda "current/count" ning maxraji).
  final int count;

  /// Ekranda ko'rsatiladigan matn.
  final String text;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Dhikr && other.count == count && other.text == text;

  @override
  int get hashCode => Object.hash(count, text);

  @override
  String toString() => 'Dhikr(count: $count, text: $text)';
}

/// Ilovadagi zikrlar ro'yxati.
///
/// Matnlar va sonlar 2021-yilgi `main.dart` dagi `mapList` dan **o'zgarmagan**
/// holda ko'chirilgan. Ularni tahrirlash foydalanuvchi ko'radigan matnni
/// o'zgartiradi va spec'ning "UI o'zgarmaydi" cheklovini buzadi.
abstract final class DhikrCatalog {
  static const List<Dhikr> all = <Dhikr>[
    Dhikr(count: 33, text: 'Субҳааналлоҳ'),
    Dhikr(count: 33, text: 'Алҳамдулиллааҳ'),
    Dhikr(count: 33, text: 'Аллоҳу Акбар'),
    Dhikr(
      count: 1,
      text: 'Лаа илааҳа иллаллоҳу ваҳдаҳув лаа шарийка лаҳ, лаҳул мулку ва '
          'лаҳул ҳамду ва ҳува ъалаа кулли шайъин қодийр',
    ),
  ];
}
```

- [ ] **Step 4: `TasbihSnapshot` ni yozish**

Create `lib/models/tasbih_snapshot.dart`:

```dart
import 'package:flutter/foundation.dart';

/// Ilovaning diskka saqlanadigan to'liq holati.
///
/// Immutable — o'zgartirish uchun [copyWith] ishlatiladi. Bu 2021-yilgi
/// kodning eng katta muammosini oldini oladi: u holatni `StatefulWidget`
/// ning mutable maydonlarida saqlar edi.
@immutable
class TasbihSnapshot {
  const TasbihSnapshot({
    required this.isDark,
    required this.current,
    required this.total,
    required this.dhikrIndex,
    required this.cycleCount,
  });

  /// Birinchi ochilishdagi holat (disk bo'sh bo'lganda).
  static const TasbihSnapshot initial = TasbihSnapshot(
    isDark: false,
    current: 0,
    total: 0,
    dhikrIndex: 0,
    cycleCount: 0,
  );

  /// Qorong'i rejim yoqilganmi.
  final bool isDark;

  /// Ekranda ko'rsatiladigan hisob ("current/count" ning suratchisi).
  final int current;

  /// Ilova o'rnatilgandan beri umumiy bosishlar soni ("Жами:").
  final int total;

  /// [DhikrCatalog.all] ichidagi joriy zikr indeksi.
  final int dhikrIndex;

  /// Sikl ichidagi ichki hisoblagich.
  ///
  /// [current] dan farq qiladi: zikr almashganda `-1` ga qo'yilib darhol
  /// `0` ga oshiriladi. Bu 2021-yilgi mantiqning bir qismi — batafsil
  /// izoh uchun `TasbihController.increment()` ga qarang.
  final int cycleCount;

  TasbihSnapshot copyWith({
    bool? isDark,
    int? current,
    int? total,
    int? dhikrIndex,
    int? cycleCount,
  }) {
    return TasbihSnapshot(
      isDark: isDark ?? this.isDark,
      current: current ?? this.current,
      total: total ?? this.total,
      dhikrIndex: dhikrIndex ?? this.dhikrIndex,
      cycleCount: cycleCount ?? this.cycleCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TasbihSnapshot &&
          other.isDark == isDark &&
          other.current == current &&
          other.total == total &&
          other.dhikrIndex == dhikrIndex &&
          other.cycleCount == cycleCount;

  @override
  int get hashCode =>
      Object.hash(isDark, current, total, dhikrIndex, cycleCount);

  @override
  String toString() =>
      'TasbihSnapshot(isDark: $isDark, current: $current, total: $total, '
      'dhikrIndex: $dhikrIndex, cycleCount: $cycleCount)';
}
```

- [ ] **Step 5: Testlar o'tishini tekshirish**

Run:
```bash
flutter test test/models/models_test.dart && flutter analyze
```

Expected: `All tests passed!` va analyze'da yangi issue yo'q.

- [ ] **Step 6: Commit**

```bash
git add lib/models/ test/models/
git commit -m "feat: add immutable Dhikr and TasbihSnapshot models

Replaces the untyped List<Map<String, dynamic>> catalog and the
mutable fields that lived on the StatefulWidget. Texts and counts are
copied verbatim from the 2021 mapList and locked with tests."
```

---

## Task 9: Repository

**Files:**
- Create: `lib/data/tasbih_repository.dart`
- Create: `test/data/tasbih_repository_test.dart`

**Interfaces:**
- Consumes: `TasbihSnapshot`, `DhikrCatalog` (Task 8)
- Produces:
  - `class TasbihRepository { static Future<TasbihRepository> open(); TasbihSnapshot load(); void save(TasbihSnapshot); Future<void> flush(); void dispose(); }`
  - Statik kalitlar: `keyIsDark`, `keyCurrent`, `keyTotal`, `keyDhikrIndex`, `keyCycleCount`
  - `static const Duration writeDebounce`

- [ ] **Step 1: Failing testni yozish**

Create `test/data/tasbih_repository_test.dart`:

```dart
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
        'textCountAllToSave': -1,
      });
      final TasbihRepository repository = await TasbihRepository.open();

      final TasbihSnapshot snapshot = repository.load();

      expect(snapshot.current, 0);
      expect(snapshot.total, 0);
      expect(snapshot.cycleCount, 0);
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
```

- [ ] **Step 2: Testni ishga tushirib, yiqilishini ko'rish**

Run:
```bash
flutter test test/data/tasbih_repository_test.dart
```

Expected: FAIL — `Target of URI doesn't exist: 'package:tasbih/data/tasbih_repository.dart'`.

- [ ] **Step 3: Repository'ni yozish**

Create `lib/data/tasbih_repository.dart`:

```dart
import 'dart:async';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/dhikr.dart';
import '../models/tasbih_snapshot.dart';

/// SharedPreferences bilan yagona muloqot nuqtasi.
///
/// Disk kalitlari 2021-yilgi versiyadan **o'zgarmagan**. Ular hech qachon
/// qayta nomlanmaydi: Play Store'dagi mavjud foydalanuvchilarning hisoblagichi
/// aynan shu nomlar ostida saqlanadi. Ichki nom (`total`) va disk kaliti
/// (`allToSave`) farq qilishi normal — bu sinf aynan shu tarjima uchun bor.
class TasbihRepository {
  TasbihRepository(this._prefs);

  static const String keyIsDark = 'isDarkToSave';
  static const String keyCurrent = 'currentToSave';
  static const String keyTotal = 'allToSave';
  static const String keyDhikrIndex = 'textCountToSave';
  static const String keyCycleCount = 'textCountAllToSave';

  /// Yozishlarni birlashtirish oynasi.
  ///
  /// 2021-yilgi kod bitta bosishda 20 ta platform channel chaqiruvi qilardi
  /// (`saveValues` 4 marta × 5 ta kalit). Debounce tez bosishda diskni
  /// himoya qiladi.
  static const Duration writeDebounce = Duration(milliseconds: 300);

  final SharedPreferences _prefs;

  Timer? _debounceTimer;
  TasbihSnapshot? _pending;

  static Future<TasbihRepository> open() async {
    return TasbihRepository(await SharedPreferences.getInstance());
  }

  /// Diskdan holatni o'qiydi.
  ///
  /// Kalit yo'q, buzilgan yoki chegaradan tashqarida bo'lsa default qaytaradi —
  /// hech qachon exception tashlamaydi. 2021-yilgi kod bu yerda `!` ishlatib
  /// birinchi ochilishda crash qilardi, va `mapList[textCount]` ni chegara
  /// tekshiruvisiz o'qib RangeError xavfini yaratardi.
  TasbihSnapshot load() {
    return TasbihSnapshot(
      isDark: _prefs.getBool(keyIsDark) ?? false,
      current: math.max(0, _prefs.getInt(keyCurrent) ?? 0),
      total: math.max(0, _prefs.getInt(keyTotal) ?? 0),
      dhikrIndex:
          (_prefs.getInt(keyDhikrIndex) ?? 0).clamp(0, DhikrCatalog.all.length - 1),
      // Pol -1, 0 emas. 2021-yilgi `changerPlus()` zikr almashganda
      // `textCountAll = -1` qo'yib DARHOL diskka yozadi (main.dart:138-145),
      // keyin `++` bilan 0 ga aylantirib qayta yozadi. Ikkala yozuv ham
      // fire-and-forget, ya'ni jarayon o'sha oraliqda o'lsa diskda `-1`
      // qoladi. Uni 0 ga clamp qilish sikl aylanishini bir bosishga
      // siljitadi — ya'ni bu qonuniy eski qiymat, buzilgan ma'lumot emas.
      cycleCount: math.max(-1, _prefs.getInt(keyCycleCount) ?? 0),
    );
  }

  /// Holatni debounce bilan saqlash uchun navbatga qo'yadi.
  void save(TasbihSnapshot snapshot) {
    _pending = snapshot;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(writeDebounce, flush);
  }

  /// Kutilayotgan yozuvni darhol diskka tushiradi.
  ///
  /// Ilova pauzaga o'tganda chaqiriladi — aks holda oxirgi bosishlar
  /// yo'qolishi mumkin.
  Future<void> flush() async {
    _debounceTimer?.cancel();
    _debounceTimer = null;

    final TasbihSnapshot? snapshot = _pending;
    if (snapshot == null) {
      return;
    }
    _pending = null;

    await Future.wait<bool>(<Future<bool>>[
      _prefs.setBool(keyIsDark, snapshot.isDark),
      _prefs.setInt(keyCurrent, snapshot.current),
      _prefs.setInt(keyTotal, snapshot.total),
      _prefs.setInt(keyDhikrIndex, snapshot.dhikrIndex),
      _prefs.setInt(keyCycleCount, snapshot.cycleCount),
    ]);
  }

  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }
}
```

- [ ] **Step 4: Testlar o'tishini tekshirish**

Run:
```bash
flutter test test/data/tasbih_repository_test.dart && flutter analyze
```

Expected: `All tests passed!`, analyze'da yangi issue yo'q.

- [ ] **Step 5: Commit**

```bash
git add lib/data/ test/data/
git commit -m "feat: add TasbihRepository with defensive reads and debounced writes

Disk keys are kept byte-identical to the 2021 schema so existing Play
Store users keep their counters; no migration code is needed.

Reads no longer use null assertions (the old getBool(...)! crashed on
first launch) and dhikrIndex is clamped, closing the RangeError that
corrupt storage could trigger on mapList[textCount].

Writes are coalesced: the old changerPlus() called saveValues() four
times per tap, i.e. 20 platform channel calls per button press."
```

---

## Task 10: Controller

**Files:**
- Create: `lib/state/tasbih_controller.dart`
- Create: `test/state/tasbih_controller_test.dart`

**Interfaces:**
- Consumes: `TasbihRepository` (Task 9), `TasbihSnapshot`, `DhikrCatalog` (Task 8)
- Produces:
  - `typedef VibrateCallback = void Function(int milliseconds);`
  - `class TasbihController { TasbihController({required TasbihRepository repository, required TasbihSnapshot initial, VibrateCallback vibrate}); final ValueNotifier<TasbihSnapshot> state; final ValueNotifier<bool> isDark; TasbihSnapshot get snapshot; Dhikr get currentDhikr; void increment(); void incrementTotalOnly(); void reset(); void selectDhikr(int index); void toggleTheme(); Future<void> flush(); void dispose(); }`
  - Konstantalar: `dhikrChangeVibrationMs = 350`, `resetVibrationMs = 500`

> **Spec'ga aniqlik:** spec 4-bo'limi "`ChangeNotifier` + `ListenableBuilder`" degan edi. Amalda ikkita `ValueNotifier` ishlatiladi (`ValueNotifier` — `ChangeNotifier` ning o'zi). Sabab: `isDark` alohida notifier bo'lgani uchun `MaterialApp` faqat theme haqiqatan almashganda qayta quriladi, har bosishda emas. Bu spec'ning "scoped rebuild" maqsadini to'liqroq bajaradi.

- [ ] **Step 1: Failing testni yozish**

Create `test/state/tasbih_controller_test.dart`:

```dart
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
```

- [ ] **Step 2: Testni ishga tushirib, yiqilishini ko'rish**

Run:
```bash
flutter test test/state/tasbih_controller_test.dart
```

Expected: FAIL — `Target of URI doesn't exist: 'package:tasbih/state/tasbih_controller.dart'`.

- [ ] **Step 3: Controller'ni yozish**

Create `lib/state/tasbih_controller.dart`:

```dart
import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

import '../data/tasbih_repository.dart';
import '../models/dhikr.dart';
import '../models/tasbih_snapshot.dart';

/// Vibratsiya chaqiruvi. Testlarda plugin'siz almashtiriladi.
typedef VibrateCallback = void Function(int milliseconds);

void _defaultVibrate(int milliseconds) {
  Vibration.vibrate(duration: milliseconds);
}

/// Ilovaning butun biznes logikasi.
///
/// Ikkita alohida notifier saqlaydi:
/// * [state] — har qanday hisoblagich o'zgarganda xabar beradi
/// * [isDark] — faqat theme almashganda xabar beradi
///
/// Ajratilgani bejiz emas: `MaterialApp` faqat [isDark] ga obuna bo'ladi,
/// shuning uchun har bosishda butun daraxt emas, faqat raqam qayta quriladi.
class TasbihController {
  TasbihController({
    required TasbihRepository repository,
    required TasbihSnapshot initial,
    VibrateCallback vibrate = _defaultVibrate,
  })  : _repository = repository,
        _vibrate = vibrate,
        state = ValueNotifier<TasbihSnapshot>(initial),
        isDark = ValueNotifier<bool>(initial.isDark);

  /// Zikr almashganda beriladigan vibratsiya davomiyligi.
  static const int dhikrChangeVibrationMs = 350;

  /// Reset bosilganda beriladigan vibratsiya davomiyligi.
  static const int resetVibrationMs = 500;

  final TasbihRepository _repository;
  final VibrateCallback _vibrate;

  /// Hisoblagichlar holati.
  final ValueNotifier<TasbihSnapshot> state;

  /// Theme holati. `ValueNotifier` qiymat haqiqatan o'zgargandagina
  /// xabar bergani uchun `MaterialApp` ortiqcha qayta qurilmaydi.
  final ValueNotifier<bool> isDark;

  TasbihSnapshot get snapshot => state.value;

  Dhikr get currentDhikr => DhikrCatalog.all[snapshot.dhikrIndex];

  void _update(TasbihSnapshot next) {
    state.value = next;
    isDark.value = next.isDark;
    _repository.save(next);
  }

  /// Asosiy tasbih tugmasi bosilganda.
  ///
  /// Mantiq 2021-yilgi `changerPlus()` dan **bir xil** ko'chirilgan, shu
  /// jumladan `cycleCount = -1` qadami ham (u darhol `+1` bilan `0` ga
  /// aylanadi). Buni "soddalashtirish" ekrandagi hisobni o'zgartiradi:
  ///
  /// * 33 lik zikr `0/33` dan `32/33` gacha ko'rsatadi, `33/33` hech qachon
  ///   ko'rinmaydi
  /// * to'liq sikl qaytganda `cycleCount` 1 dan boshlanadi, shuning uchun
  ///   ikkinchi aylanada birinchi zikr bir bosish qisqa bo'ladi
  ///
  /// Ikkalasi ham unit testlar bilan qulflangan — spec 5.5-bo'limiga qarang.
  void increment() {
    int current = snapshot.current;
    int dhikrIndex = snapshot.dhikrIndex;
    int cycleCount = snapshot.cycleCount;

    if (cycleCount < DhikrCatalog.all[dhikrIndex].count - 1) {
      current++;
    } else if (dhikrIndex >= DhikrCatalog.all.length - 1) {
      dhikrIndex = 0;
      current = 0;
      cycleCount = 0;
      _vibrate(dhikrChangeVibrationMs);
    } else {
      dhikrIndex++;
      current = 0;
      cycleCount = -1;
      _vibrate(dhikrChangeVibrationMs);
    }

    _update(
      snapshot.copyWith(
        current: current,
        dhikrIndex: dhikrIndex,
        cycleCount: cycleCount + 1,
        total: snapshot.total + 1,
      ),
    );
  }

  /// Qorong'i ekranda bosilganda: faqat umumiy hisob oshadi.
  void incrementTotalOnly() {
    _update(snapshot.copyWith(total: snapshot.total + 1));
  }

  /// Reset tugmasi. Theme tanlovi saqlanadi.
  void reset() {
    _vibrate(resetVibrationMs);
    _update(
      snapshot.copyWith(
        current: 0,
        total: 0,
        dhikrIndex: 0,
        cycleCount: 0,
      ),
    );
  }

  /// Dialogdan zikr tanlanganda.
  ///
  /// `cycleCount` ataylab tegilmaydi — 2021-yilgi `selectText` shunday
  /// ishlagan.
  void selectDhikr(int index) {
    if (index < 0 || index >= DhikrCatalog.all.length) {
      return;
    }
    _update(snapshot.copyWith(dhikrIndex: index, current: 0));
  }

  void toggleTheme() {
    _update(snapshot.copyWith(isDark: !snapshot.isDark));
  }

  /// Kutilayotgan yozuvni darhol diskka tushiradi.
  Future<void> flush() => _repository.flush();

  void dispose() {
    state.dispose();
    isDark.dispose();
    _repository.dispose();
  }
}
```

- [ ] **Step 4: Testlar o'tishini tekshirish**

Run:
```bash
flutter test test/state/tasbih_controller_test.dart && flutter analyze
```

Expected: `All tests passed!` (14 ta test), analyze'da yangi issue yo'q.

- [ ] **Step 5: Commit**

```bash
git add lib/state/ test/state/
git commit -m "feat: add TasbihController holding all business logic

Counting is a line-by-line port of the 2021 changerPlus(), including
the cycleCount = -1 step. Two quirks it produces are deliberately kept
and locked with tests: 33/33 is never displayed, and the first dhikr is
one tap shorter on the second pass. Both are user-visible, so changing
them would violate the UI-unchanged constraint.

State is split across two ValueNotifiers so MaterialApp rebuilds only
when the theme actually flips, not on every tap."
```

---

## Task 11: Theme

**Files:**
- Create: `lib/theme/app_theme.dart`

**Interfaces:**
- Consumes: —
- Produces:
  - `abstract final class AppColors { static const Color navy, gold, panel, darkAppBar; }`
  - `abstract final class AppTheme { static ThemeData of({required bool isDark}); }`

- [ ] **Step 1: Theme faylini yozish**

Create `lib/theme/app_theme.dart`:

```dart
import 'package:flutter/material.dart';

/// Ilovaning rang tokenlari.
///
/// Qiymatlar 2021-yilgi koddan aynan ko'chirilgan. Ularni o'zgartirish
/// foydalanuvchi ko'radigan ko'rinishni o'zgartiradi.
abstract final class AppColors {
  /// Asosiy fon va primary rang.
  static const Color navy = Color.fromRGBO(2, 25, 69, 1);

  /// Matn va ikonkalar rangi.
  static const Color gold = Color.fromRGBO(224, 191, 94, 1);

  /// Yarim shaffof panellar (zikr matni, "Жами:") foni.
  static const Color panel = Color(0xff021233);

  /// Qorong'i ekrandagi AppBar foni.
  static const Color darkAppBar = Color.fromARGB(31, 103, 103, 103);
}

/// Ilova temasi.
abstract final class AppTheme {
  /// Panellarning shaffoflik darajasi (`all.dart` va `listText.dart` dagi
  /// `withOpacity(0.8)` / `withOpacity(0.80)` — ikkalasi bir xil).
  static const double panelOpacity = 0.8;

  static ThemeData of({required bool isDark}) {
    return ThemeData(
      // Ilova 2021-yilda Material 2 da qurilgan. Zamonaviy Flutter'da
      // useMaterial3 default `true` bo'lib, u AppBar sarlavha uslubi
      // (M2: 20px w500, M3: 22px w400), elevation, surface tint va
      // typography'ni o'zgartiradi. Play'dagi versiya bilan bir xil
      // ko'rinish uchun M2 aniq qulflanadi.
      useMaterial3: false,
      fontFamily: 'Andika',
      primaryColor: AppColors.navy,
      scaffoldBackgroundColor: isDark ? Colors.black : AppColors.navy,
      textTheme: const TextTheme(
        // Material 3 da `bodyText2` shu nomga o'zgargan.
        bodyMedium: TextStyle(color: AppColors.gold),
      ),
    );
  }
}
```

- [ ] **Step 2: Kompilyatsiyani tekshirish**

Run:
```bash
flutter analyze lib/theme/app_theme.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/theme/
git commit -m "refactor: extract colors and theme into design tokens

Values are copied verbatim from main.dart, all.dart, listText.dart and
dark_theme.dart, where they were repeated as inline literals."
```

---

## Task 12: Ko'rsatuvchi widget'lar

**Files:**
- Create: `lib/widgets/counter_display.dart`
- Create: `lib/widgets/total_badge.dart`

**Interfaces:**
- Consumes: `TasbihController` (Task 10), `AppColors`, `AppTheme` (Task 11)
- Produces:
  - `class CounterDisplay extends StatelessWidget { const CounterDisplay({required TasbihController controller, Key? key}); }`
  - `class TotalBadge extends StatelessWidget { const TotalBadge({required TasbihController controller, Key? key}); }`

- [ ] **Step 1: `CounterDisplay` ni yozish**

Create `lib/widgets/counter_display.dart`:

```dart
import 'package:flutter/material.dart';

import '../models/dhikr.dart';
import '../models/tasbih_snapshot.dart';
import '../state/tasbih_controller.dart';

/// Joriy hisob: "current/count".
///
/// `present.dart` ning o'rnini bosadi. U `StatefulWidget` edi, lekin
/// hech qanday holat saqlamasdi.
class CounterDisplay extends StatelessWidget {
  const CounterDisplay({required this.controller, super.key});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TasbihSnapshot>(
      valueListenable: controller.state,
      builder: (BuildContext context, TasbihSnapshot snapshot, Widget? child) {
        final Dhikr dhikr = DhikrCatalog.all[snapshot.dhikrIndex];
        return Center(
          child: Text(
            '${snapshot.current}/${dhikr.count}',
            style: const TextStyle(fontSize: 72, fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 2: `TotalBadge` ni yozish**

Create `lib/widgets/total_badge.dart`:

```dart
import 'package:flutter/material.dart';

import '../models/tasbih_snapshot.dart';
import '../state/tasbih_controller.dart';
import '../theme/app_theme.dart';

/// Umumiy hisob: "Жами: N".
///
/// `all.dart` ning o'rnini bosadi.
class TotalBadge extends StatelessWidget {
  const TotalBadge({required this.controller, super.key});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TasbihSnapshot>(
      valueListenable: controller.state,
      builder: (BuildContext context, TasbihSnapshot snapshot, Widget? child) {
        return Container(
          padding: const EdgeInsets.all(10.0),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.transparent),
            borderRadius: const BorderRadius.all(Radius.circular(30.0)),
            color: AppColors.panel.withValues(alpha: AppTheme.panelOpacity),
          ),
          child: Text(
            'Жами: ${snapshot.total}',
            style: const TextStyle(fontSize: 22),
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 3: Kompilyatsiyani tekshirish**

Run:
```bash
flutter analyze lib/widgets/counter_display.dart lib/widgets/total_badge.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/widgets/counter_display.dart lib/widgets/total_badge.dart
git commit -m "refactor: port present.dart and all.dart to scoped widgets

Both were StatefulWidgets that held no state. They now subscribe to
controller.state through ValueListenableBuilder, so a tap repaints only
these two widgets instead of the whole MaterialApp.

withOpacity is replaced by withValues; 204/255 == 0.8 exactly, so the
rendered colour is unchanged."
```

---

## Task 13: Interaktiv widget'lar

**Files:**
- Create: `lib/widgets/dhikr_picker_dialog.dart`
- Create: `lib/widgets/dhikr_label.dart`
- Create: `lib/widgets/tasbih_button.dart`

**Interfaces:**
- Consumes: `TasbihController` (Task 10), `AppColors`, `AppTheme` (Task 11)
- Produces:
  - `Future<void> showDhikrPicker({required BuildContext context, required TasbihController controller})`
  - `class DhikrLabel extends StatelessWidget { const DhikrLabel({required TasbihController controller, Key? key}); }`
  - `class TasbihButton extends StatefulWidget { const TasbihButton({required TasbihController controller, Key? key}); }`

- [ ] **Step 1: Dialog'ni yozish**

Create `lib/widgets/dhikr_picker_dialog.dart`:

```dart
import 'package:flutter/material.dart';

import '../models/dhikr.dart';
import '../state/tasbih_controller.dart';

/// Zikr tanlash dialogi.
///
/// `main.dart:161-221` dagi `selectText` ning o'rnini bosadi.
///
/// Diqqat: ichkaridagi `Column` da `mainAxisSize` ataylab berilmagan
/// (ya'ni `MainAxisSize.max`). Uni `min` ga o'zgartirish dialog balandligini
/// o'zgartiradi — 2021-yilgi ko'rinish shunday edi.
Future<void> showDhikrPicker({
  required BuildContext context,
  required TasbihController controller,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int index = 0; index < DhikrCatalog.all.length; index++)
              Container(
                padding: const EdgeInsets.all(4.0),
                width: double.infinity,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.black, width: 1.5),
                  ),
                ),
                child: InkWell(
                  onTap: () {
                    controller.selectDhikr(index);
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(DhikrCatalog.all[index].text),
                ),
              ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('YOPISH'),
          ),
        ],
      );
    },
  );
}
```

- [ ] **Step 2: `DhikrLabel` ni yozish**

Create `lib/widgets/dhikr_label.dart`:

```dart
import 'package:flutter/material.dart';

import '../models/dhikr.dart';
import '../models/tasbih_snapshot.dart';
import '../state/tasbih_controller.dart';
import '../theme/app_theme.dart';
import 'dhikr_picker_dialog.dart';

/// Joriy zikr matni. Bosilganda tanlash dialogini ochadi.
///
/// `listText.dart` ning o'rnini bosadi (fayl nomi Dart konvensiyasini
/// buzardi va analyzer `file_names` ogohlantirishini berardi).
class DhikrLabel extends StatelessWidget {
  const DhikrLabel({required this.controller, super.key});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TasbihSnapshot>(
      valueListenable: controller.state,
      builder: (BuildContext context, TasbihSnapshot snapshot, Widget? child) {
        final Dhikr dhikr = DhikrCatalog.all[snapshot.dhikrIndex];
        return Center(
          child: GestureDetector(
            onTap: () => showDhikrPicker(
              context: context,
              controller: controller,
            ),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.transparent),
                borderRadius: const BorderRadius.all(Radius.circular(30.0)),
                color: AppColors.panel.withValues(alpha: AppTheme.panelOpacity),
              ),
              child: Text(
                dhikr.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  // Uzun zikr (count == 1) kichikroq shrift bilan sig'adi.
                  fontSize: dhikr.count == 1 ? 14 : 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 3: `TasbihButton` ni yozish**

Create `lib/widgets/tasbih_button.dart`:

```dart
import 'package:flutter/material.dart';

import '../state/tasbih_controller.dart';

/// Asosiy tasbih tugmasi. Har bosishda biroz buriladi.
///
/// `buttons.dart` + `rotation.dart` ning o'rnini bosadi. `rotation.dart`
/// Flutter 2.0 dan beri frameworkda mavjud `AnimatedRotation` ning qo'lda
/// yozilgan nusxasi edi (67 qator), shuning uchun o'chirildi.
///
/// Burilish burchagi widget'ning o'z holati: u diskka saqlanmaydi va
/// 2021-yilgi versiyada ham saqlanmagan.
class TasbihButton extends StatefulWidget {
  const TasbihButton({required this.controller, super.key});

  final TasbihController controller;

  @override
  State<TasbihButton> createState() => _TasbihButtonState();
}

class _TasbihButtonState extends State<TasbihButton> {
  /// Har bosishdagi burilish (gradus). 2021-yilgi qiymat.
  static const double _degreesPerTap = 15.0;

  static const Duration _rotationDuration = Duration(milliseconds: 300);

  int _tapCount = 0;

  void _handleTap() {
    setState(() => _tapCount++);
    widget.controller.increment();
  }

  @override
  Widget build(BuildContext context) {
    // Burilish har bosishda animatsiya qiladi. RepaintBoundary'siz u ortidagi
    // to'liq ekranli fon rasmi ham qayta chiziladi.
    return RepaintBoundary(
      child: AnimatedRotation(
        // AnimatedRotation gradus emas, aylanish (turn) qabul qiladi.
        turns: _tapCount * _degreesPerTap / 360.0,
        duration: _rotationDuration,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            InkWell(
              onTap: _handleTap,
              borderRadius: BorderRadius.circular(180),
              child: Image.asset(
                'assets/images/image.png',
                width: 250,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Kompilyatsiyani tekshirish**

Run:
```bash
flutter analyze lib/widgets/
```

Expected: `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/widgets/dhikr_picker_dialog.dart lib/widgets/dhikr_label.dart lib/widgets/tasbih_button.dart
git commit -m "refactor: port the interactive widgets

- selectText() moves out of main.dart into showDhikrPicker()
- listText.dart becomes dhikr_label.dart (the old name broke the Dart
  file naming convention and triggered a file_names lint)
- buttons.dart + rotation.dart collapse into tasbih_button.dart;
  rotation.dart was a hand-written copy of Flutter's AnimatedRotation
- the button gets a RepaintBoundary so its rotation no longer repaints
  the full-screen background behind it"
```

---

## Task 14: Ekranlar, app va main — golden'lar o'zgarmasligi shart

**Files:**
- Create: `lib/screens/light_screen.dart`
- Create: `lib/screens/dark_screen.dart`
- Create: `lib/app.dart`
- Modify: `lib/main.dart` (to'liq qayta yoziladi)
- Modify: `test/golden/screens_golden_test.dart` (import va pump qilinadigan widget)
- Delete: `lib/screens/first_theme.dart`, `lib/screens/dark_theme.dart`
- Delete: `lib/widgets/all.dart`, `buttons.dart`, `listText.dart`, `present.dart`, `rotation.dart`

**Interfaces:**
- Consumes: barcha oldingi tasklar
- Produces:
  - `class LightScreen extends StatelessWidget { const LightScreen({required TasbihController controller, Key? key}); }`
  - `class DarkScreen extends StatelessWidget { const DarkScreen({required TasbihController controller, Key? key}); }`
  - `class TasbihApp extends StatefulWidget { const TasbihApp({required TasbihController controller, Key? key}); }`
  - `Future<void> main()`

> **Bu taskning asosiy tekshiruvi — Task 4 dagi golden'lar o'zgarmasdan o'tishi.** `--update-goldens` bu yerda **ishlatilmaydi**.

- [ ] **Step 1: `LightScreen` ni yozish**

Create `lib/screens/light_screen.dart`:

```dart
import 'package:flutter/material.dart';

import '../state/tasbih_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/counter_display.dart';
import '../widgets/dhikr_label.dart';
import '../widgets/tasbih_button.dart';
import '../widgets/total_badge.dart';

/// Yorug' rejim ekrani. `first_theme.dart` ning o'rnini bosadi.
class LightScreen extends StatelessWidget {
  const LightScreen({required this.controller, super.key});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 45,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          onPressed: controller.toggleTheme,
          icon: const Icon(Icons.dark_mode, color: AppColors.gold),
        ),
        title: const Text('Тасбиҳ', style: TextStyle(color: AppColors.gold)),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.restart_alt, color: AppColors.gold),
            onPressed: controller.reset,
          ),
        ],
      ),
      body: SafeArea(
        // SingleChildScrollView ataylab saqlangan. Ichidagi Container
        // balandligi `ekran - 56`, SafeArea ichidagi joy esa
        // `ekran - statusBar - navBar - 45`. Zamonaviy qurilmada Container
        // balandroq, ya'ni bu scroll view haqiqatan ozgina scroll qiladi.
        // Uni olib tashlash RenderFlex overflow beradi. Spec 6.3.
        child: SingleChildScrollView(
          child: Container(
            width: MediaQuery.of(context).size.width,
            // kToolbarHeight = 56.0. AppBar `toolbarHeight: 45` bo'lsa ham,
            // 2021-yilgi kod bu yerda `AppBar().preferredSize.height` ni
            // ishlatgan — u default AppBar yaratadi va 56 qaytaradi.
            // 45 ga o'zgartirish layoutni 11px siljitadi. Spec 6.3.
            height: MediaQuery.of(context).size.height - kToolbarHeight,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/background.png'),
                fit: BoxFit.cover,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(15.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DhikrLabel(controller: controller),
                  CounterDisplay(controller: controller),
                  Column(
                    children: <Widget>[
                      TasbihButton(controller: controller),
                      TotalBadge(controller: controller),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: `DarkScreen` ni yozish**

Create `lib/screens/dark_screen.dart`:

```dart
import 'package:flutter/material.dart';

import '../models/tasbih_snapshot.dart';
import '../state/tasbih_controller.dart';
import '../theme/app_theme.dart';

/// Qorong'i rejim ekrani. `dark_theme.dart` ning o'rnini bosadi.
///
/// Eski versiya `StatefulWidget` edi, lekin hech qanday holat saqlamasdi.
class DarkScreen extends StatelessWidget {
  const DarkScreen({required this.controller, super.key});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 45,
        backgroundColor: AppColors.darkAppBar,
        centerTitle: true,
        leading: IconButton(
          onPressed: controller.toggleTheme,
          icon: const Icon(Icons.light_mode, color: Colors.white),
        ),
        title: const Text('Тасбиҳ', style: TextStyle(color: Colors.white)),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.restart_alt, color: Colors.white),
            onPressed: controller.reset,
          ),
        ],
      ),
      body: InkWell(
        onTap: controller.incrementTotalOnly,
        highlightColor: Colors.transparent,
        radius: 0,
        child: SizedBox(
          height: MediaQuery.of(context).size.height,
          width: MediaQuery.of(context).size.width,
          child: Center(
            heightFactor: 4.3,
            child: ValueListenableBuilder<TasbihSnapshot>(
              valueListenable: controller.state,
              builder:
                  (BuildContext context, TasbihSnapshot snapshot, Widget? child) {
                return Text(
                  snapshot.total.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 90),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: `TasbihApp` ni yozish**

Create `lib/app.dart`:

```dart
import 'package:flutter/material.dart';

import 'screens/dark_screen.dart';
import 'screens/light_screen.dart';
import 'state/tasbih_controller.dart';
import 'theme/app_theme.dart';

/// Ilovaning ildizi.
///
/// `controller.isDark` ga obuna bo'ladi, `controller.state` ga emas —
/// shuning uchun `MaterialApp` faqat theme almashganda qayta quriladi.
/// Hisoblagich o'zgarishi faqat o'z widget'ini qayta quradi.
class TasbihApp extends StatefulWidget {
  const TasbihApp({required this.controller, super.key});

  final TasbihController controller;

  @override
  State<TasbihApp> createState() => _TasbihAppState();
}

class _TasbihAppState extends State<TasbihApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ilova fonga o'tganda kutilayotgan debounce'li yozuvni majburan
    // diskka tushiramiz — aks holda oxirgi bosishlar yo'qolishi mumkin.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      widget.controller.flush();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.controller.isDark,
      builder: (BuildContext context, bool isDark, Widget? child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.of(isDark: isDark),
          home: isDark
              ? DarkScreen(controller: widget.controller)
              : LightScreen(controller: widget.controller),
        );
      },
    );
  }
}
```

- [ ] **Step 4: `main.dart` ni qayta yozish**

`lib/main.dart` ning butun mazmunini quyidagiga almashtiring:

```dart
import 'package:flutter/material.dart';

import 'app.dart';
import 'data/tasbih_repository.dart';
import 'models/tasbih_snapshot.dart';
import 'state/tasbih_controller.dart';

Future<void> main() async {
  // SharedPreferences platform channel'idan `runApp` dan oldin foydalanish
  // uchun binding kerak.
  WidgetsFlutterBinding.ensureInitialized();

  // Holat bir marta, ilova ishga tushishidan oldin yuklanadi.
  // 2021-yilgi kod buni `build()` ichida qilardi, bu esa
  // build -> async o'qish -> setState -> build ... cheksiz siklini
  // yaratardi va har frame'da diskka murojaat qilardi.
  final TasbihRepository repository = await TasbihRepository.open();
  final TasbihSnapshot initial = repository.load();

  runApp(
    TasbihApp(
      controller: TasbihController(
        repository: repository,
        initial: initial,
      ),
    ),
  );
}
```

- [ ] **Step 5: Eski fayllarni o'chirish**

Run:
```bash
git rm lib/screens/first_theme.dart lib/screens/dark_theme.dart \
       lib/widgets/all.dart lib/widgets/buttons.dart \
       lib/widgets/listText.dart lib/widgets/present.dart \
       lib/widgets/rotation.dart
```

- [ ] **Step 6: Golden testni yangi widget'ga moslash**

`test/golden/screens_golden_test.dart` da import qatorini almashtiring:

```dart
import 'package:tasbih/main.dart';
```
→
```dart
import 'package:tasbih/app.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/state/tasbih_controller.dart';
```

Va har bir testda `await tester.pumpWidget(MyApp());` qatorini quyidagiga almashtiring:

```dart
    final TasbihRepository repository = await TasbihRepository.open();
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          vibrate: (int _) {},
        ),
      ),
    );
```

Boshqa hech narsa — surface o'lchami, mock qiymatlar, golden fayl nomlari — **o'zgartirilmaydi**.

- [ ] **Step 7: Analyze — endi butunlay toza bo'lishi kerak**

Run:
```bash
flutter analyze
```

Expected: `No issues found!`

Bu spec'ning muvaffaqiyat mezonlaridan biri. Task 3 dan qolgan `must_be_immutable`, `avoid_print`, `withOpacity`, `file_names`, `use_key_in_widget_constructors` — hammasi shu yerda yo'qoladi.

- [ ] **Step 8: Golden'lar o'zgarmaganini tekshirish — eng muhim qadam**

Run:
```bash
flutter test test/golden/screens_golden_test.dart
```

Expected: `All tests passed!`

> **`--update-goldens` ISHLATMANG.** Agar test yiqilsa, refactor ko'rinishni o'zgartirgan. Flutter farq rasmlarini `test/golden/failures/` ga yozadi (u `.gitignore` da) — ularni ochib, farqni toping va **kodni** tuzating, golden'ni emas.
>
> Tez-tez uchraydigan sabablar:
> - `kToolbarHeight` o'rniga `45` yozilgan (11px siljish)
> - `useMaterial3: false` `AppTheme.of()` da tushib qolgan
> - dialogdagi `Column` ga `mainAxisSize: MainAxisSize.min` qo'shilgan
> - `withValues(alpha:)` o'rniga boshqa qiymat
> - `setUpAll(loadGoldenFonts)` `setUpAll(loadAndikaFont)` ga qaytarilgan — bu MaterialIcons'ni o'chiradi, AppBar ikonkalari bo'sh kvadratga aylanadi va **gate ikonkalarga ko'r bo'lib qoladi**

Kutilayotgan MD5'lar (o'zgarmasligi shart):

```
e13c51c476b255adb985b1ea7d198f72  dark_screen.png            (Task 15 da o'zgarmadi)
27593712571ca2ded29c8732b842be97  dhikr_picker_dialog.png
88e90beee46f70f4c51c17991eb7c49e  light_screen.png
9a2f10fa8352d2d3a3db4f91ee220ca0  light_screen_long_dhikr.png
```

> Bu qiymatlar **Task 15 dan keyingi** baseline. Undan oldingi to'plam (`a1630297…`, `a44f1d61…`, `727dd74a…`) refactor ko'rinishni saqlaganini isbotlash uchun ishlatilgan va o'sha vazifasini bajarib bo'lgan. Task 16–18 uchun yuqoridagi yangi qiymatlar amal qiladi.

Tekshirish: `md5 -r test/golden/goldens/*.png`

> **Golden'lar nimani himoya QILMAYDI.** Ular faqat birinchi kadrni oladi: bosishdan keyingi holat, tugmaning aylanishi (`15°` / `300 ms` / `Curves.linear`), hisoblash mantig'i, 1–2-zikrlar va dialogdan tanlagandan keyingi ekran **qamrab olinmagan**. Bularni unit va widget testlar himoya qiladi (Task 10, 17). "Golden'lar o'tdi" ni "hammasi joyida" deb tushunmang.

- [ ] **Step 9: Barcha testlarni ishga tushirish**

Run:
```bash
flutter test
```

Expected: `All tests passed!`

- [ ] **Step 10: Qurilmada tekshirish**

Run:
```bash
flutter run --debug
```

Qo'lda tekshiring:
- Tugma bosilganda hisob oshadi va tugma buriladi
- 33-bosishda vibratsiya beradi va zikr almashadi
- Zikr matnini bosish dialogni ochadi; tanlash matnni o'zgartiradi
- Reset ikonkasi hisobni nollaydi va uzunroq vibratsiya beradi
- Oy ikonkasi qorong'i ekranga o'tkazadi; u yerdagi bosish faqat "Жами" ni oshiradi
- Ilovani yopib qayta oching → hisob saqlangan

- [ ] **Step 11: Commit**

```bash
git add lib/ test/golden/screens_golden_test.dart
git add -u lib/
git commit -m "refactor: replace the god-object MyApp with a layered architecture

main.dart drops from 258 lines to 25 and now only wires the layers
together. The old MyApp kept mutable state on the StatefulWidget
(must_be_immutable), called an async getValues() from build() (an
infinite rebuild loop that hit the disk every frame), and passed eight
positional arguments to FirstTheme, where the 7th was named
textCountAll but actually received the grand total.

State is loaded once before runApp. Every widget takes named required
parameters. flutter analyze is now clean.

Verified: the golden baseline from the previous commit passes
unchanged, so nothing about the appearance moved."
```

---

## Task 15: Assetlarni WebP'ga o'tkazish

**Files:**
- Create: `assets/images/background.webp`, `assets/images/image.webp`
- Delete: `assets/images/background.png`, `assets/images/image.png`
- Modify: `lib/screens/light_screen.dart` (asset yo'li + `cacheWidth`/`cacheHeight`)
- Modify: `lib/widgets/tasbih_button.dart` (asset yo'li + `cacheWidth`)
- Modify: `test/golden/golden_helper.dart` (asset yo'llari)
- Regenerate: `test/golden/goldens/*.png`

**Interfaces:**
- Consumes: Task 14 dagi ekranlar
- Produces: kichraytirilgan assetlar, `< 15 MiB` rasm xotirasi

- [ ] **Step 1: WebP vositasini o'rnatish**

Run:
```bash
brew install webp
```

Expected: `cwebp` buyrug'i mavjud bo'ladi. Tekshiring:
```bash
cwebp -version
```

- [ ] **Step 2: Hozirgi holatni o'lchash**

Run:
```bash
sips -g pixelWidth -g pixelHeight assets/images/background.png assets/images/image.png
du -sh assets/images/
```

Expected: `background.png` 3543×4961, `image.png` 2500×2500, jami ~4.7 MB.

- [ ] **Step 3: Fonni konvertatsiya qilish**

Fon — alpha'siz tekis grafika, shuning uchun lossy WebP mos.

Run:
```bash
sips -Z 2016 assets/images/background.png --out /tmp/bg_resized.png >/dev/null
cwebp -q 88 /tmp/bg_resized.png -o assets/images/background.webp
ls -la assets/images/background.webp
```

Expected: `background.webp` yaratildi, hajmi ~150–250 KB.

- [ ] **Step 4: Mandalani konvertatsiya qilish**

Mandala'da alpha kanali va oltin gradient bor — lossy siqish banding berishi mumkin, shuning uchun lossless.

Run:
```bash
sips -Z 750 assets/images/image.png --out /tmp/btn_resized.png >/dev/null
cwebp -lossless -exact /tmp/btn_resized.png -o assets/images/image.webp
ls -la assets/images/image.webp
```

`-exact` bayrog'i to'liq shaffof piksellardagi RGB qiymatlarini saqlaydi — usiz chekkalarda halo paydo bo'lishi mumkin.

Expected: `image.webp` yaratildi.

- [ ] **Step 5: Natijani ko'z bilan tekshirish**

Run:
```bash
dwebp assets/images/background.webp -o /tmp/bg_check.png && open /tmp/bg_check.png
dwebp assets/images/image.webp -o /tmp/btn_check.png && open /tmp/btn_check.png
```

Tekshiring:
- Fondagi to'q ko'k tekis maydonlarda **banding** (chiziqli o'tishlar) yo'q
- Islimiy naqsh chetlari toza
- Mandaladagi oltin gradient silliq, shaffof fon oq emas

Agar fonda banding ko'rinsa, 3-qadamni `-q 95` bilan qayta bajaring. Yana ko'rinsa `-lossless` ishlating.

- [ ] **Step 6: `LightScreen` da asset yo'li va `cacheHeight` ni yangilash**

`lib/screens/light_screen.dart` dagi `decoration:` blokini almashtiring:

```dart
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/background.png'),
                fit: BoxFit.cover,
              ),
            ),
```
→
```dart
            decoration: const BoxDecoration(
              image: DecorationImage(
                // ResizeImage dekod qilinadigan xotirani asset hajmidan
                // qat'i nazar cheklaydi — kelajakda kimdir kattaroq rasm
                // qo'yib yuborsa ham himoya ishlaydi.
                image: ResizeImage(
                  AssetImage('assets/images/background.webp'),
                  height: 2016,
                  policy: ResizeImagePolicy.fit,
                ),
                fit: BoxFit.cover,
              ),
            ),
```

- [ ] **Step 7: `TasbihButton` da asset yo'li va `cacheWidth` ni yangilash**

`lib/widgets/tasbih_button.dart` dagi `Image.asset` chaqiruvini almashtiring:

```dart
              child: Image.asset(
                'assets/images/image.png',
                width: 250,
              ),
```
→
```dart
              child: Image.asset(
                'assets/images/image.webp',
                width: 250,
                // Rasm 250 logical px kenglikda chiziladi. 3x DPI da bu 750
                // fizik piksel — undan kattasini dekod qilish bekor xotira.
                cacheWidth: 750,
              ),
```

- [ ] **Step 8: Golden yordamchisidagi asset yo'llarini yangilash**

> 🔴 **Bu qadam Task 15 dagi eng xavfli joy.** `precacheAppImages()` widget'lar bilan **aynan bir xil `ImageProvider`** ni yechishi shart. Widget `ResizeImage(AssetImage(...), height: 2016)` ga o'tsa, lekin yordamchi yalang'och `AssetImage(...)` ni yechsa — kesh kaliti mos kelmaydi, precache **noto'g'ri yozuvni** isitadi, golden'lar rasmsiz kadr oladi, va o'sha bo'sh kadr yangi baseline'ga **muzlatib qo'yiladi**.
>
> Ya'ni test yashil bo'ladi va xato faqat qurilmada ko'rinadi. Yo'lni ham, provider turini ham birga o'zgartiring.

`test/golden/golden_helper.dart` da:

```dart
      const AssetImage('assets/images/background.png'),
      const AssetImage('assets/images/image.png'),
```
→
```dart
      const AssetImage('assets/images/background.webp'),
      const AssetImage('assets/images/image.webp'),
```

- [ ] **Step 9: Eski PNG'larni o'chirish**

Run:
```bash
git rm assets/images/background.png assets/images/image.png
```

- [ ] **Step 10: Golden'larni qayta baseline qilish va farqni ko'rish**

Run:
```bash
flutter test test/golden/screens_golden_test.dart
```

Expected: FAIL — bu **kutilgan** natija. Asset o'zgarishi pikselni ozgina o'zgartiradi.

`test/golden/failures/` dagi `*_masterImage.png` (eski) va `*_testImage.png` (yangi) fayllarini yonma-yon oching va tekshiring: farq faqat siqish/o'lcham shovqini bo'lishi kerak — joylashuv, o'lcham, rang siljishi **bo'lmasligi** kerak.

Farq maqbul bo'lsa:
```bash
flutter test --update-goldens test/golden/screens_golden_test.dart
flutter test
```

Expected: `All tests passed!`

- [ ] **Step 11: Yutuqni o'lchash**

Run:
```bash
du -sh assets/images/
sips -g pixelWidth -g pixelHeight assets/images/*.webp 2>/dev/null || \
  (dwebp assets/images/background.webp -o /tmp/b.png >/dev/null 2>&1 && sips -g pixelWidth -g pixelHeight /tmp/b.png)
```

Expected: `assets/images/` < 400 KB (avval 4.7 MB).

Xotira hisobi: `1440×2016×4 B ≈ 11 MiB` + `750×750×4 B ≈ 2.1 MiB` = **~13 MiB** (avval ~91 MiB).

- [ ] **Step 12: Qurilmada tekshirish**

Run:
```bash
flutter run --release
```

Fon va mandala to'g'ri ko'rinishini, ilova ravon ishlashini tekshiring.

- [ ] **Step 13: Commit**

```bash
git add assets/images/background.webp assets/images/image.webp
git add lib/screens/light_screen.dart lib/widgets/tasbih_button.dart
git add test/golden/golden_helper.dart test/golden/goldens/
git add -u assets/ lib/ test/
git commit -m "perf: convert assets to WebP and cap decoded image memory

background.png was 3543x4961 and image.png 2500x2500, decoding to
about 91 MiB of RGBA at runtime. Flutter's ImageCache defaults to a
100 MiB budget, so these two images alone kept it permanently full.
image.png was also decoded at 2500px to be drawn 250 logical px wide.

Background: resized and encoded lossy (flat artwork, no alpha).
Mandala: resized and encoded lossless with -exact (gold gradient plus
alpha, where lossy risks banding and edge halos).

ResizeImage and cacheWidth cap decoded memory regardless of asset
size. Assets drop from 4.7 MB to under 400 KB and image memory from
~91 MiB to ~13 MiB.

Goldens were re-baselined and the diffs reviewed by eye: compression
noise only, no shift in layout, size or colour."
```

---

## Task 16: Shrift subseti (shartli)

**Files:**
- Modify: `assets/fonts/Andika-Regular.ttf`

**Interfaces:**
- Consumes: Task 15 dagi golden'lar
- Produces: kichraytirilgan shrift **yoki** o'zgarishsiz asl shrift

> Bu task **shartli**. Ikkala qabul mezoni bajarilmasa — o'zgarish qaytariladi va bu normal holat. Boshqa hech narsa bunga bog'liq emas.

- [ ] **Step 1: `fonttools` ni o'rnatish**

Run:
```bash
python3 -m pip install --user fonttools brotli
```

Tekshiring:
```bash
python3 -m fontTools.subset --help >/dev/null && echo "OK"
```

- [ ] **Step 2: Asl shriftni zaxiraga olish**

Run:
```bash
cp assets/fonts/Andika-Regular.ttf /tmp/Andika-Regular.original.ttf
ls -la /tmp/Andika-Regular.original.ttf
```

Expected: ~784 KB.

- [ ] **Step 3: Subset qilish**

Ilova matni faqat Kirill (zikrlar, "Тасбиҳ", "Жами:") va Lotin ("YOPISH", raqamlar).

Run:
```bash
python3 -m fontTools.subset assets/fonts/Andika-Regular.ttf \
  --unicodes="U+0000-00FF,U+0400-04FF" \
  --layout-features='*' \
  --output-file=/tmp/Andika-subset.ttf
ls -la /tmp/Andika-subset.ttf
```

- [ ] **Step 4: 2-qabul mezonini tekshirish — hajm**

Run:
```bash
test $(stat -f%z /tmp/Andika-subset.ttf) -lt 409600 && echo "MEZON OK: < 400 KB" || echo "MEZON BAJARILMADI"
```

`MEZON BAJARILMADI` chiqsa — 8-qadamga o'ting (bekor qilish).

- [ ] **Step 5: Subsetni o'rnatish**

Run:
```bash
cp /tmp/Andika-subset.ttf assets/fonts/Andika-Regular.ttf
flutter pub get
```

- [ ] **Step 6: 1-qabul mezonini tekshirish — golden'lar piksel-ma-piksel bir xil**

Run:
```bash
flutter test test/golden/screens_golden_test.dart
```

Expected: `All tests passed!` — golden'lar **o'zgarmasdan** o'tishi shart.

Yiqilsa — subset ilovada ishlatiladigan belgini olib tashlagan. 8-qadamga o'ting.

- [ ] **Step 7: Qurilmada tekshirish va commit**

Run:
```bash
flutter run --debug
```

Barcha ekranlarda Kirill matn to'g'ri ko'rinishini tekshiring (kvadratcha yoki bo'sh joy yo'q), ayniqsa uzun 4-zikrni.

```bash
git add assets/fonts/Andika-Regular.ttf
git commit -m "perf: subset Andika to Latin-1 and Cyrillic

The app renders only Cyrillic (the dhikr texts, Тасбиҳ, Жами:) and
Latin (YOPISH, digits), but shipped the full 784 KB face.

Verified: goldens pass unchanged, so no glyph the app uses was lost."
```

Task shu yerda tugadi — 8-qadam bajarilmaydi.

- [ ] **Step 8: Bekor qilish (faqat 4 yoki 6-qadam yiqilgan bo'lsa)**

Run:
```bash
cp /tmp/Andika-Regular.original.ttf assets/fonts/Andika-Regular.ttf
flutter pub get
flutter test
```

Expected: `All tests passed!`

Run:
```bash
git status --short assets/fonts/
```

Expected: bo'sh (fayl asl holatida).

Bu natijani foydalanuvchiga xabar qiling: shrift subseti qabul mezonlariga javob bermadi, asl shrift saqlandi. Bu rejalashtirilgan natijalardan biri, xato emas.

---

## Task 17: Widget testlar va coverage

**Files:**
- Create: `test/widgets/interaction_test.dart`
- Modify: `analysis_options.yaml`

**Interfaces:**
- Consumes: barcha oldingi tasklar
- Produces: `flutter test --coverage` da ≥ 80%

- [ ] **Step 1: Widget testlarini yozish**

Create `test/widgets/interaction_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/app.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/state/tasbih_controller.dart';
import 'package:tasbih/widgets/tasbih_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpApp(
    WidgetTester tester, {
    Map<String, Object> stored = const <String, Object>{},
  }) async {
    SharedPreferences.setMockInitialValues(stored);
    final TasbihRepository repository = await TasbihRepository.open();
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          vibrate: (int _) {},
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('tugma bosilganda hisoblagich oshadi',
      (WidgetTester tester) async {
    await pumpApp(tester);

    expect(find.text('0/33'), findsOneWidget);

    await tester.tap(find.byType(TasbihButton));
    await tester.pump();

    expect(find.text('1/33'), findsOneWidget);
    expect(find.text('Жами: 1'), findsOneWidget);
  });

  testWidgets('oy ikonkasi qorong\'i ekranga o\'tkazadi',
      (WidgetTester tester) async {
    await pumpApp(tester);

    expect(find.byIcon(Icons.dark_mode), findsOneWidget);

    await tester.tap(find.byIcon(Icons.dark_mode));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.light_mode), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode), findsNothing);
  });

  testWidgets('qorong\'i ekranda bosish faqat umumiy hisobni oshiradi',
      (WidgetTester tester) async {
    await pumpApp(tester, stored: <String, Object>{
      'isDarkToSave': true,
      'allToSave': 40,
    });

    expect(find.text('40'), findsOneWidget);

    // DarkScreen'dagi yagona InkWell — butun body'ni qoplaydigan bosish
    // maydoni. AppBar'dagi IconButton'lar InkWell emas, InkResponse
    // ishlatadi, shuning uchun bu topilma noaniq emas.
    await tester.tap(find.byType(InkWell));
    await tester.pump();

    expect(find.text('41'), findsOneWidget);
  });

  testWidgets('zikr matnini bosish dialogni ochadi va tanlov matnni o\'zgartiradi',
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
  });

  testWidgets('YOPISH dialogni tanlovsiz yopadi', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Субҳааналлоҳ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('YOPISH'));
    await tester.pumpAndSettle();

    expect(find.text('YOPISH'), findsNothing);
    expect(find.text('Субҳааналлоҳ'), findsOneWidget);
  });

  testWidgets('tugma har bosishda 15 gradusga buriladi (300ms, linear)',
      (WidgetTester tester) async {
    await pumpApp(tester);

    AnimatedRotation rotation() =>
        tester.widget<AnimatedRotation>(find.byType(AnimatedRotation));

    // Golden testlar faqat birinchi kadrni oladi, ya'ni tugma har doim
    // burchak 0 da suratga tushadi. Aylanish parametrlarini FAQAT shu test
    // himoya qiladi — ularsiz Task 13 da 15 gradusni 30 ga o'zgartirib
    // yuborish sezilmay qoladi.
    expect(rotation().turns, 0.0);
    expect(rotation().duration, const Duration(milliseconds: 300));
    expect(rotation().curve, Curves.linear);

    await tester.tap(find.byType(TasbihButton));
    await tester.pump();

    expect(rotation().turns, closeTo(15 / 360, 1e-9));

    await tester.tap(find.byType(TasbihButton));
    await tester.pump();

    expect(rotation().turns, closeTo(30 / 360, 1e-9));
  });

  testWidgets('reset ikonkasi hisoblagichlarni nollaydi',
      (WidgetTester tester) async {
    await pumpApp(tester, stored: <String, Object>{
      'currentToSave': 12,
      'allToSave': 500,
      'textCountToSave': 1,
      'textCountAllToSave': 12,
    });

    expect(find.text('12/33'), findsOneWidget);
    expect(find.text('Жами: 500'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.restart_alt));
    await tester.pump();

    expect(find.text('0/33'), findsOneWidget);
    expect(find.text('Жами: 0'), findsOneWidget);
    expect(find.text('Субҳааналлоҳ'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Testlarni ishga tushirish**

Run:
```bash
flutter test test/widgets/interaction_test.dart
```

Expected: `All tests passed!` (6 ta test)

- [ ] **Step 3: Lint qoidalarini kuchaytirish**

`analysis_options.yaml` dagi `linter:` blokini quyidagi bilan almashtiring (`include:` qatori o'z joyida qoladi):

```yaml
linter:
  rules:
    # `Function` o'rniga aniq tiplar. 2021-yilgi kodda tipsiz `Function`
    # parametrlari argumentlar chalkashib ketishiga imkon bergan edi.
    - always_declare_return_types
    - avoid_print
    - prefer_const_constructors
    - prefer_const_declarations
    - prefer_final_locals
    - unawaited_futures
    - use_super_parameters
```

- [ ] **Step 4: Analyze va formatlash**

Run:
```bash
flutter analyze
```

Expected: `No issues found!`

Yangi lint'lar issue ko'rsatsa, ularni tuzating (odatda `const` qo'shish yoki `await` qo'yish).

Keyin formatlashni tekshiring:

```bash
dart format --set-exit-if-changed lib/ test/
```

Expected: exit 0, `Formatted 0 files`.

**Farq chiqishi kutilmoqda** — Tasklar 8–14 rejadagi kod bloklarini so'zma-so'z ko'chirgan, ular esa Dart 3.12 ning "tall style" formatiga mos emas. Bu ataylab qilingan: har bir task o'z faylini alohida formatlaganida, commit qilingan kod rejadagi listinglardan farq qilib ketardi va review qiyinlashardi.

Shuning uchun formatlash **bir marta, shu yerda** bajariladi:

```bash
dart format lib/ test/
```

Expected: bir nechta fayl o'zgaradi. Bu **normal**, regressiya emas — o'zgarish faqat qator uzilishlari, hech qanday token, satr yoki qiymat tegilmaydi.

So'ng majburiy tekshiruv:

```bash
flutter test && dart format --output=none --set-exit-if-changed lib/ test/
```

Expected: `All tests passed!` va exit 0.

> Golden'lar formatlashdan **o'zgarmasligi shart** — u render'ga umuman ta'sir qilmaydi. Agar o'zgarsa, bu formatlash emas: to'xtang va sababni toping.
>
> Diff kattaligiga qarab uni "shunchaki formatlash" deb o'tkazib yubormang — `git diff --stat` da faqat kutilgan fayllar borligini tekshiring.

- [ ] **Step 5: Coverage o'lchash**

Run:
```bash
flutter test --coverage
```

Expected: `All tests passed!` va `coverage/lcov.info` yaratiladi.

Run:
```bash
awk -F: '/^LF:/{f+=$2} /^LH:/{h+=$2} END{printf "Coverage: %.1f%% (%d/%d qator)\n", h/f*100, h, f}' coverage/lcov.info
```

Expected: **≥ 80%**.

80% dan past bo'lsa, qaysi fayl qoplanmaganini toping:
```bash
awk -F: '/^SF:/{file=$2} /^LF:/{lf=$2} /^LH:/{if(lf>0) printf "%5.1f%%  %s\n", $2/lf*100, file}' coverage/lcov.info | sort -n
```

Eng past faylga test qo'shing. `lib/main.dart` past bo'lishi normal — u faqat wiring.

- [ ] **Step 6: Commit**

`coverage/` commit qilinmaydi — u generatsiya qilinadigan artefakt. Avval uni `.gitignore` ga qo'shing:

```bash
grep -qxF 'coverage/' .gitignore || printf '\n# Test coverage output\ncoverage/\n' >> .gitignore
```

```bash
git add test/widgets/ analysis_options.yaml .gitignore
git add -u lib/ test/
git commit -m "test: add widget interaction tests and tighten lints

Covers the flows a user actually performs: tapping the counter, the
theme toggle, dark-screen tapping, opening the dhikr picker, selecting
and dismissing it, and reset.

Enables lints that would have caught the original defects, notably
avoid_print and use_super_parameters."
```

---

## Task 18: Release tayyorgarligi

**Files:**
- Modify: `pubspec.yaml` (`version:`)

**Interfaces:**
- Consumes: barcha oldingi tasklar
- Produces: chiqarishga tayyor branch

- [ ] **Step 1: `version:` qatori — TEGILMAYDI**

> **Foydalanuvchi Play Console'dagi hozirgi `versionCode` ni bilmasligini aytdi.** Shuning uchun `pubspec.yaml` dagi `version:` qatori **o'zgartirilmaydi** va hozirgi `1.0.0+1` holida qoladi.
>
> Buni taxmin qilib qo'yish mumkin emas: Play'dagi raqamdan kichik yoki teng `versionCode` bilan yuklash rad etiladi, va noto'g'ri raqam qo'yish keyinchalik chalkashlik keltiradi.
>
> Bu **yagona qolgan qo'lda bajariladigan qadam** bo'lib qoladi va yakuniy hisobotda aniq ko'rsatiladi.

- [ ] **Step 2: Release uchun qolgan qadamni hujjatlashtirish**

`docs/RELEASE.md` faylini yarating va unga quyidagilarni yozing:

```markdown
# Release qadamlari

Bu modernizatsiya tugagan. Chiqarishdan oldin ikkita qadam qoldi —
ikkalasi ham qo'lda bajariladi.

## 1. versionCode

Play Console → Tasbih → Production → eng oxirgi release'dagi
`versionCode` raqamini oling.

`pubspec.yaml` dagi qatorni yangilang:

    version: 1.1.0+<o'sha raqam + 1>

Hozir u `1.0.0+1` da turibdi va ataylab tegilmagan — Play'dagi
haqiqiy raqam noma'lum edi.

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
      Qurilmani burab ham ko'ring. Batafsil: reja Task 18 Step 5.

Qurilma bo'lmasa — Play'ning **internal testing** trekiga yuklang,
production'ga emas.
```

Faylni commit qiling.

- [ ] **Step 3: Yakuniy to'liq tekshiruv**

Run:
```bash
flutter analyze
```
Expected: `No issues found!`

Run:
```bash
flutter test
```
Expected: `All tests passed!`

Run:
```bash
flutter test --coverage && awk -F: '/^LF:/{f+=$2} /^LH:/{h+=$2} END{printf "Coverage: %.1f%%\n", h/f*100}' coverage/lcov.info
```
Expected: ≥ 80%

Run:
```bash
du -sh assets/
```
Expected: < 1 MB (shrift subseti bajarilganiga qarab).

- [ ] **Step 4: Release build'ni qurilmada tekshirish**

Run:
```bash
flutter run --release
```

Bu R8 va signing'ni birgalikda tekshiradi. Qo'lda tekshiring:
- Ilova ochiladi va crash qilmaydi
- Tugma bosilganda hisob oshadi, tugma buriladi
- Vibratsiya ishlaydi (R8 plugin sinfini o'chirmagan)
- Zikr dialogi ochiladi va tanlov ishlaydi
- Theme almashadi
- Ilovani yopib qayta oching → **hisob saqlangan** (SharedPreferences ishlayapti)

**Edge-to-edge — alohida va sinchkovlik bilan tekshiring.** Bu golden testlar **printsipial ravishda** ushlay olmaydigan yagona xavf: Flutter widget testlari Android tizim panellari insetlarini simulyatsiya qilmaydi.

`targetSdk 30 → 36` majburiy edi (Play talabi), lekin Android 15+ da u edge-to-edge'ni majburiy qiladi — ilova oynasi status bar va navigatsiya paneli **ortiga cho'ziladi**. Android 16 da `windowOptOutEdgeToEdgeEnforcement` butunlay e'tiborsiz qoldiriladi, ya'ni bu o'zgarishdan qochib bo'lmaydi.

Loyihadagi holat: `LightScreen` `SafeArea` bilan o'ralgan, **`DarkScreen` esa yo'q** va u `SizedBox(height: MediaQuery.of(context).size.height)` ishlatadi — edge-to-edge'da bu qiymat tizim panellari maydonini ham o'z ichiga oladi.

Har ikki ekranda tekshiring:
- Matn status bar yoki soat ostiga kirib ketmayaptimi
- Pastdagi gesture bar hisoblagich yoki "Жами:" ustiga tushmayaptimi
- `RenderFlex overflow` sariq-qora chizig'i yo'qmi
- Qurilmani burab ko'ring (landscape)

Agar muammo topilsa — bu **haqiqiy regressiya**, garchi golden'lar yashil bo'lsa ham. `DarkScreen` ga `SafeArea` qo'shish yechim bo'lishi mumkin; u golden'larni o'zgartiradi, shuning uchun farqni qo'lda ko'rib chiqib qayta baseline qilish kerak bo'ladi.

> Bu punkt tashlab ketilmaydi. Qurilma bo'lmasa, Play'ga **internal testing** trekiga yuklab, real telefonda tekshiring — production'ga emas.

- [ ] **Step 5: Eski ma'lumot bilan migratsiyani tekshirish — kritik**

Bu qadam mavjud foydalanuvchilar ma'lumoti saqlanishini tasdiqlaydi.

Qurilmada `adb` orqali eski sxemadagi qiymatlarni yozing:
```bash
adb shell run-as uz.iportal.tasbih01.tasbih ls shared_prefs/
```

Expected: `FlutterSharedPreferences.xml` fayli ko'rinadi.

Run:
```bash
adb shell run-as uz.iportal.tasbih01.tasbih cat shared_prefs/FlutterSharedPreferences.xml
```

Expected: `flutter.allToSave`, `flutter.currentToSave`, `flutter.textCountToSave` kabi kalitlar. Ilovada ko'rsatilgan "Жами:" raqami `allToSave` qiymatiga mos kelishi kerak.

> Agar `run-as` ruxsat bermasa (release build debuggable emas), bu qadamni o'tkazib yuboring va o'rniga qo'lda tekshiring: 4-qadamda hisobni oshiring, ilovani **butunlay yoping** (recent apps'dan swipe), qayta oching — hisob saqlangan bo'lishi kerak.

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml
git commit -m "chore: bump version for the modernization release

versionName 1.1.0, versionCode set one above the current Play Console
value. applicationId is unchanged, so Play treats this as an update
and existing users keep their saved counters."
```

- [ ] **Step 7: Yakuniy holatni foydalanuvchiga xabar qilish**

Quyidagilarni hisobot qiling:
- `flutter analyze` natijasi
- Test soni va coverage foizi
- `assets/` hajmi (avval 5.3 MB)
- Hisoblangan rasm xotirasi (avval ~91 MiB)
- Release build qurilmada tekshirilgani
- Branch: `chore/modernization-2026`, `master` ga merge qilinmagan

Merge yoki PR qarorini foydalanuvchiga qoldiring — bu reja avtomatik merge qilmaydi.

---

## Yakuniy tekshiruv jadvali

| Spec mezoni | Qayerda bajariladi | Qanday tekshiriladi |
|---|---|---|
| `flutter analyze` 0 issue | Task 14 Step 7, Task 17 Step 4 | `flutter analyze` |
| Rasm xotirasi < 15 MiB | Task 15 | Step 11 hisobi |
| Rasm assetlari < 400 KB | Task 15 | `du -sh assets/images/` |
| Disk yozuvi 1×, debounced | Task 9 | `tasbih_repository_test.dart` |
| `build()` da I/O yo'q | Task 14 Step 4 | `main.dart` da yuklanadi |
| targetSdk 36 | Task 6 | `flutter run --release` |
| Coverage ≥ 80% | Task 17 Step 5 | `flutter test --coverage` |
| UI piksel-ma-piksel o'zgarmagan | Task 4 → Task 14 Step 8 | golden testlar |
| applicationId o'zgarmagan | Task 6 | `build.gradle.kts` |
| SharedPreferences kalitlari o'zgarmagan | Task 9 | `tasbih_repository_test.dart` oxirgi testi + Task 18 Step 5 |
| Yangi runtime dependency yo'q | Task 3 | `pubspec.yaml` |
| Faqat Android | Task 5 | `ls -d ios web macos windows linux` |
