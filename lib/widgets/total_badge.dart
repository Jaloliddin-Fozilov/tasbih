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
