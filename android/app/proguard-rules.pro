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
