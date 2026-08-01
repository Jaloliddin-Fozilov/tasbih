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
                // ResizeImage dekod qilinadigan xotirani asset hajmidan
                // qat'i nazar cheklaydi — kelajakda kimdir kattaroq rasm
                // qo'yib yuborsa ham himoya ishlaydi.
                //
                // Bu provider `test/golden/golden_helper.dart` dagi
                // `precacheAppImages()` bilan **aynan** bir xil bo'lishi shart
                // (yo'l, tur, o'lcham, policy). Aks holda kesh kaliti mos
                // kelmaydi va golden'lar rasmsiz kadr oladi.
                image: ResizeImage(
                  AssetImage('assets/images/background.webp'),
                  height: 2016,
                  policy: ResizeImagePolicy.fit,
                ),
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
