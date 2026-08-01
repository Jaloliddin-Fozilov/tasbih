import 'dart:async';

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
    // Avval `flush()`, keyin `dispose()` — bu tartib majburiy.
    // `TasbihRepository.dispose()` kutilayotgan debounce taymerini shunchaki
    // bekor qiladi, shuning uchun teskari tartibda oxirgi bosishlar diskka
    // umuman yetib bormaydi. `State.dispose()` sinxron bo'lgani uchun
    // `await` qilib bo'lmaydi — zanjir `whenComplete` bilan tuziladi va
    // `dispose()` aynan bir marta, eng oxirida chaqiriladi.
    final TasbihController controller = widget.controller;
    unawaited(controller.flush().whenComplete(controller.dispose));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ilova fonga o'tganda kutilayotgan debounce'li yozuvni majburan
    // diskka tushiramiz — aks holda oxirgi bosishlar yo'qoladi.
    //
    // Android'da jarayon ko'pincha `State.dispose()` umuman ishlamasdan
    // o'ldiriladi, shuning uchun foydalanuvchining hisobini amalda aynan shu
    // hook himoya qiladi.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(widget.controller.flush());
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
