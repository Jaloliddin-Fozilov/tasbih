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
///
/// Diqqat: `Border.all(color: Colors.transparent)` o'lik kod emas. Rang
/// shaffof bo'lsa ham, standart `width: 1.0` bola widget'ni har tomondan
/// 1px ichkariga suradi — uni olib tashlash panelni har o'q bo'yicha 2px
/// kichraytiradi.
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
