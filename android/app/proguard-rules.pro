# Flutter engine embedding. R8 bularni ishlatilmagan deb hisoblaydi, chunki
# ular faqat native koddan chaqiriladi.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Play Core — bu ilova uni ISHLATMAYDI, lekin yuqoridagi `io.flutter.**`
# qoidasi uni majburan tortib keladi.
#
# Manifest `android:name="${applicationName}"` ishlatadi, u `android.app.Application`
# ga yechiladi — ya'ni `FlutterPlayStoreSplitApplication` hech qayerdan
# chaqirilmaydi. Keep qoidasisiz R8 uni shunchaki tashlab yuborardi. Lekin
# `io.flutter.**` uni saqlab qoladi va R8 uning ota-sinfini
# (`com.google.android.play.core.splitcompat.SplitCompatApplication`) topa olmaydi.
# Xuddi shu `PlayStoreDeferredComponentManager` uchun ham — u dynamic feature
# modullar uchun, ular bu ilovada yo'q.
#
# Bu qatorlarni O'CHIRMANG, agar yuqoridagi `io.flutter.**` qoidasi joyida bo'lsa —
# build darhol yiqiladi (`Missing classes detected while running R8`).
-dontwarn com.google.android.play.core.**

# TODO (keyingi release): `io.flutter.**` keng keep qoidasini olib tashlash
# to'g'riroq yechim. Flutter Gradle Plugin o'zining `flutter_proguard_rules.pro`
# faylida plugin sinflarini allaqachon himoya qiladi:
#     -if class * implements io.flutter.embedding.engine.plugins.FlutterPlugin
#     -keep,allowshrinking,allowobfuscation class <1>
# Undan keyin Play Core havolalari o'z-o'zidan yo'qoladi va ~438 sinf ortiqcha
# saqlanmaydi. Lekin bu o'zgarishning xatosi RUNTIME'da chiqadi (kesilgan plugin),
# shuning uchun uni faqat qurilmada tekshirish imkoni bo'lganda qiling.

# vibration plugin — platform channel orqali reflection bilan chaqiriladi.
-keep class com.benjaminabel.vibration.** { *; }

# device_info_plus — vibration 3.x uni vibration_platform_interface orqali
# tortadi. To'g'ridan-to'g'ri ishlatilmasa ham, plugin registrant uni ro'yxatga
# oladi va u ham platform channel orqali chaqiriladi.
-keep class dev.fluttercommunity.plus.device_info.** { *; }
