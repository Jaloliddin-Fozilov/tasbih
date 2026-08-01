# Tekshirilgan toolchain qiymatlari

Manba: `flutter create` shabloni + `FlutterExtension.kt`, stable kanal.
Sana: 2026-08-01
Flutter: 3.44.8 (channel stable, revision 058e0af2c2)
Dart: 3.12.2

| Komponent | Qiymat |
|---|---|
| Gradle | 9.1.0 |
| AGP | 9.0.1 |
| Kotlin | 2.3.20 |
| Java | 17 |
| compileSdk | 36 |
| minSdk | 24 |
| targetSdk | 36 |
| ndkVersion | 28.2.13676358 |

Task 6 va Task 7 aynan shu qiymatlardan foydalanadi.

## Main kanal bilan farqlar

Spec'dagi jadval Flutter `3.47.0-0.3.pre` (main, 2026-03-25 checkout) dan olingan
edi. Stable'da uchta qiymat farq qiladi:

| Komponent | main (eski spec) | stable (haqiqiy) |
|---|---|---|
| Gradle | 8.14 | **9.1.0** |
| AGP | 8.11.1 | **9.0.1** |
| Kotlin | 2.2.20 | **2.3.20** |

Java, compileSdk, minSdk, targetSdk va ndkVersion o'zgarmadi.

## Manba fayllar

`compileSdk` / `minSdk` / `targetSdk` / `ndkVersion` defaultlari stable'da
`FlutterPluginConstants.kt` da emas, quyidagi ikki faylda turadi (ikkalasi
ham bir xil qiymatni beradi):

- `packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt`
- `packages/flutter_tools/lib/src/android/gradle_utils.dart`

Gradle / AGP / Kotlin / Java `flutter create` shablonidan olindi:

- `android/gradle/wrapper/gradle-wrapper.properties` → `gradle-9.1.0-all.zip`
- `android/settings.gradle.kts` → `com.android.application` 9.0.1,
  `org.jetbrains.kotlin.android` 2.3.20
- `android/app/build.gradle.kts` → `JavaVersion.VERSION_17`,
  `jvmTarget = JvmTarget.JVM_17`

## Shablondagi `gradle.properties`

AGP 9 shabloni ikkita yangi flagni qo'shadi — Task 6 buni hisobga olishi kerak:

```properties
org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
android.useAndroidX=true
# This newDsl flag was added by the Flutter template
android.newDsl=false
# This builtInKotlin flag was added by the Flutter template
android.builtInKotlin=false
```

Eslatma: `android.enableJetifier` shablonda umuman yo'q — AGP 9 da olib
tashlangan.
