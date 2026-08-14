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
    // AGP 8+ da manifest'dagi `package` atributi olib tashlangan; u shu yerga ko'chdi.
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
        // pubspec.yaml dagi `version:` dan keladi. Eski kod bu yerda
        // qattiq yozilgan `versionCode 2` ni ishlatardi.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            // DIQQAT — bu ikki chaqiruv turli bazaga nisbatan hal bo'ladi va
            // ularni "izchillik uchun" bir xil qilish signing'ni buzadi:
            //   file("key.jks")                    -> android/app/key.jks   (:app moduli)
            //   rootProject.file("key.properties") -> android/key.properties
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            // R8 (minify), resurs qisqartirish va proguard-rules.pro Flutter Gradle
            // Plugin tomonidan sukut bo'yicha qo'shiladi. Ularni shu yerda qo'lda
            // yozish `flutter build --no-shrink` ni ishlamaydigan qilib qo'yadi:
            // plugin `plugins {}` bosqichida ishlaydi, bu blok esa undan keyin.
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
