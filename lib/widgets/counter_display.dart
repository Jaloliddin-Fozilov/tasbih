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
