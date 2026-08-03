import 'package:flutter/material.dart';

import '../models/tasbih_snapshot.dart';
import '../state/tasbih_controller.dart';
import '../theme/app_theme.dart';

/// Qorong'i rejim ekrani. `dark_theme.dart` ning o'rnini bosadi.
///
/// Eski versiya `StatefulWidget` edi, lekin hech qanday holat saqlamasdi.
class DarkScreen extends StatelessWidget {
  const DarkScreen({required this.controller, super.key});

  final TasbihController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 45,
        backgroundColor: AppColors.darkAppBar,
        centerTitle: true,
        leading: IconButton(
          onPressed: controller.toggleTheme,
          icon: const Icon(Icons.light_mode, color: Colors.white),
        ),
        title: const Text('Тасбиҳ', style: TextStyle(color: Colors.white)),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.restart_alt, color: Colors.white),
            onPressed: controller.reset,
          ),
        ],
      ),
      body: InkWell(
        onTap: controller.incrementTotalOnly,
        highlightColor: Colors.transparent,
        radius: 0,
        child: SizedBox(
          height: MediaQuery.of(context).size.height,
          width: MediaQuery.of(context).size.width,
          child: Center(
            heightFactor: 4.3,
            child: ValueListenableBuilder<TasbihSnapshot>(
              valueListenable: controller.state,
              builder:
                  (
                    BuildContext context,
                    TasbihSnapshot snapshot,
                    Widget? child,
                  ) {
                    return Text(
                      snapshot.total.toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 90),
                    );
                  },
            ),
          ),
        ),
      ),
    );
  }
}
