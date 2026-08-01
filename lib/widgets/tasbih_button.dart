import 'package:flutter/material.dart';

import '../state/tasbih_controller.dart';

/// Asosiy tasbih tugmasi. Har bosishda biroz buriladi.
///
/// `buttons.dart` + `rotation.dart` ning o'rnini bosadi. `rotation.dart`
/// Flutter 2.0 dan beri frameworkda mavjud `AnimatedRotation` ning qo'lda
/// yozilgan nusxasi edi (67 qator), shuning uchun o'chirildi.
///
/// Parametrlarning mosligi (golden'lar buni ushlay olmaydi — ular tugmani
/// faqat 0 burchakda suratga oladi):
/// * burchak: `buttons.dart` `angle: _counter * 15` (gradus) berardi,
///   `rotation.dart` esa uni ichkarida radianga o'girardi. `AnimatedRotation`
///   gradus emas, aylanish (turn) qabul qiladi: `_tapCount * 15 / 360`.
/// * davomiylik: `buttons.dart` da `Duration(milliseconds: 300)`.
/// * curve: `buttons.dart` curve bermasdi, `rotation.dart` ning standarti
///   `Curves.linear` edi. `ImplicitlyAnimatedWidget.curve` standarti ham
///   `Curves.linear`, shuning uchun bu yerda ham berilmaydi.
/// * alignment: `rotation.dart` `Transform.rotate` ni `alignment` bermasdan
///   ishlatardi — standarti `Alignment.center`. `AnimatedRotation.alignment`
///   standarti ham `Alignment.center`.
///
/// Burilish burchagi widget'ning o'z holati: u diskka saqlanmaydi va
/// 2021-yilgi versiyada ham saqlanmagan.
class TasbihButton extends StatefulWidget {
  const TasbihButton({required this.controller, super.key});

  final TasbihController controller;

  @override
  State<TasbihButton> createState() => _TasbihButtonState();
}

class _TasbihButtonState extends State<TasbihButton> {
  /// Har bosishdagi burilish (gradus). 2021-yilgi qiymat.
  static const double _degreesPerTap = 15.0;

  static const Duration _rotationDuration = Duration(milliseconds: 300);

  int _tapCount = 0;

  void _handleTap() {
    setState(() => _tapCount++);
    widget.controller.increment();
  }

  @override
  Widget build(BuildContext context) {
    // Burilish har bosishda animatsiya qiladi. RepaintBoundary'siz u ortidagi
    // to'liq ekranli fon rasmi ham qayta chiziladi.
    return RepaintBoundary(
      child: AnimatedRotation(
        // AnimatedRotation gradus emas, aylanish (turn) qabul qiladi.
        turns: _tapCount * _degreesPerTap / 360.0,
        duration: _rotationDuration,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            InkWell(
              onTap: _handleTap,
              borderRadius: BorderRadius.circular(180),
              child: Image.asset(
                'assets/images/image.webp',
                width: 250,
                // Rasm 250 logical px kenglikda chiziladi. 3x DPI da bu 750
                // fizik piksel — undan kattasini dekod qilish bekor xotira.
                //
                // `Image.asset` buni ichkarida
                // `ResizeImage(AssetImage(...), width: 750)` ga o'giradi —
                // `precacheAppImages()` aynan shu providerni yechishi shart.
                cacheWidth: 750,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
