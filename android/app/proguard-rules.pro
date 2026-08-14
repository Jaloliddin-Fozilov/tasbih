# Flutter engine embedding. R8 bularni ishlatilmagan deb hisoblaydi, chunki
# ular faqat native koddan chaqiriladi.
-keep class io.flutter.** { *; }

# vibration plugin — platform channel orqali reflection bilan chaqiriladi.
-keep class com.benjaminabel.vibration.** { *; }

# device_info_plus — `vibration` uni `vibration_platform_interface` orqali
# tortadi (1.9.0 da ham, 3.x da ham). Ilova uni to'g'ridan-to'g'ri
# ishlatmaydi, lekin plugin registrant uni ro'yxatga oladi va u ham
# platform channel orqali chaqiriladi.
# Tekshirish: flutter pub deps --style=compact | grep device_info
-keep class dev.fluttercommunity.plus.device_info.** { *; }

# Play Core — bu ilova uni ISHLATMAYDI, lekin yuqoridagi `io.flutter.**`
# qoidasi uni majburan tortib keladi.
#
# Manifest `android:name="${applicationName}"` ishlatadi, u `android.app.Application`
# ga yechiladi — ya'ni `FlutterPlayStoreSplitApplication` hech qayerdan
# chaqirilmaydi. Keep qoidasisiz R8 uni shunchaki tashlab yuborardi. Lekin
# `io.flutter.**` uni saqlab qoladi va R8 uning ota-sinfini
# (`com.google.android.play.core.splitcompat.SplitCompatApplication`) topa olmaydi.
#
# Bu qatorni O'CHIRMANG, agar yuqoridagi `io.flutter.**` qoidasi joyida bo'lsa —
# build darhol yiqiladi (`Missing classes detected while running R8`).
-dontwarn com.google.android.play.core.**
