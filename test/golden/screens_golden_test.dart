import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasbih/app.dart';
import 'package:tasbih/data/tasbih_repository.dart';
import 'package:tasbih/state/tasbih_controller.dart';

import 'golden_helper.dart';

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('yorug\' ekran ko\'rinishi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': false,
      'currentToSave': 7,
      'allToSave': 1234,
      'textCountToSave': 0,
      'textCountAllToSave': 7,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    final TasbihRepository repository = await TasbihRepository.open();
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          vibrate: (int _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/light_screen.png'),
    );
  });

  testWidgets('uzun zikr matni (14px shrift) ko\'rinishi', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': false,
      'currentToSave': 0,
      'allToSave': 99,
      'textCountToSave': 3,
      'textCountAllToSave': 0,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    final TasbihRepository repository = await TasbihRepository.open();
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          vibrate: (int _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/light_screen_long_dhikr.png'),
    );
  });

  testWidgets('qorong\'i ekran ko\'rinishi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': true,
      'currentToSave': 0,
      'allToSave': 1234,
      'textCountToSave': 0,
      'textCountAllToSave': 0,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    final TasbihRepository repository = await TasbihRepository.open();
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          vibrate: (int _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dark_screen.png'),
    );
  });

  testWidgets('zikr tanlash dialogi ko\'rinishi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'isDarkToSave': false,
      'currentToSave': 0,
      'allToSave': 0,
      'textCountToSave': 0,
      'textCountAllToSave': 0,
      'countToSave': 33,
    });

    await prepareSurface(tester);
    await precacheAppImages(tester);
    final TasbihRepository repository = await TasbihRepository.open();
    await tester.pumpWidget(
      TasbihApp(
        controller: TasbihController(
          repository: repository,
          initial: repository.load(),
          vibrate: (int _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Субҳааналлоҳ'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dhikr_picker_dialog.png'),
    );
  });
}
