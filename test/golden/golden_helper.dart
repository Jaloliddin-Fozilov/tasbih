import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Golden testlar uchun barqaror ekran o'lchami.
///
/// Bu qiymat hech qachon o'zgartirilmaydi — o'zgartirilsa barcha golden
/// fayllar yaroqsiz bo'ladi va "UI o'zgarmadi" tekshiruvi ma'nosini yo'qotadi.
const Size kGoldenSurfaceSize = Size(1080, 2400);

/// Andika shriftini test muhitiga yuklaydi.
///
/// `flutter test` maxsus shriftlarni avtomatik yuklamaydi — yuklanmasa matn
/// fallback shrift bilan chiziladi va golden'lar haqiqiy ilovaga mos kelmaydi.
Future<void> loadAndikaFont() async {
  final FontLoader loader = FontLoader('Andika')
    ..addFont(rootBundle.load('assets/fonts/Andika-Regular.ttf'));
  await loader.load();
}

/// MaterialIcons shriftini test muhitiga yuklaydi.
///
/// Yuklanmasa `Icons.*` glifi o'rniga bo'sh to'rtburchak ("tofu") chiziladi.
/// Har bir yetishmayotgan glif bir xil to'rtburchak bo'lgani uchun golden'lar
/// ikonka almashtirilganini sezmay qoladi — ya'ni baseline aynan shu joyda ko'r
/// bo'ladi. `uses-material-design: true` bo'lgani uchun shrift test asset
/// bundle'ida `fonts/MaterialIcons-Regular.otf` yo'lida mavjud.
Future<void> loadMaterialIconsFont() async {
  final FontLoader loader = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await loader.load();
}

/// Golden testlar uchun barcha kerakli shriftlarni yuklaydi.
Future<void> loadGoldenFonts() async {
  await loadAndikaFont();
  await loadMaterialIconsFont();
}

/// Ilova rasmlarini test rasm keshiga oldindan yuklaydi.
///
/// Bu bo'lmasa `Image.asset` va `DecorationImage` golden olinayotgan paytda
/// hali bo'sh bo'ladi va rasm o'rniga bo'sh joy chiqadi.
Future<void> precacheAppImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final AssetImage provider in <AssetImage>[
      const AssetImage('assets/images/background.png'),
      const AssetImage('assets/images/image.png'),
    ]) {
      final ImageStream stream = provider.resolve(ImageConfiguration.empty);
      final Completer<void> completer = Completer<void>();
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (ImageInfo info, bool synchronousCall) {
          if (!completer.isCompleted) {
            completer.complete();
          }
          stream.removeListener(listener);
        },
        onError: (Object error, StackTrace? stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
          stream.removeListener(listener);
        },
      );
      stream.addListener(listener);
      await completer.future;
    }
  });
}

/// Golden olish uchun barqaror surface tayyorlaydi.
Future<void> prepareSurface(WidgetTester tester) async {
  tester.view.physicalSize = kGoldenSurfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
