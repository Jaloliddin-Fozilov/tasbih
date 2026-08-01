import 'package:flutter/material.dart';

import 'app.dart';
import 'data/tasbih_repository.dart';
import 'models/tasbih_snapshot.dart';
import 'state/tasbih_controller.dart';

Future<void> main() async {
  // SharedPreferences platform channel'idan `runApp` dan oldin foydalanish
  // uchun binding kerak.
  WidgetsFlutterBinding.ensureInitialized();

  // Holat bir marta, ilova ishga tushishidan oldin yuklanadi.
  // 2021-yilgi kod buni `build()` ichida qilardi, bu esa
  // build -> async o'qish -> setState -> build ... cheksiz siklini
  // yaratardi va har frame'da diskka murojaat qilardi.
  final TasbihRepository repository = await TasbihRepository.open();
  final TasbihSnapshot initial = repository.load();

  runApp(
    TasbihApp(
      controller: TasbihController(
        repository: repository,
        initial: initial,
      ),
    ),
  );
}
