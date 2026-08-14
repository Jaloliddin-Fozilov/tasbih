import 'package:flutter/material.dart';
import './rotation.dart';

class Buttons extends StatefulWidget {
  final Function() changerPlus;
  final int textCountAll;

  const Buttons(this.changerPlus, this.textCountAll, {Key? key})
      : super(key: key);

  @override
  State<Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<Buttons> {
  int _counter = 0;
  @override
  Widget build(BuildContext context) {
    return AnimatedRotationCustom(
      angle: _counter * 15,
      duration: const Duration(milliseconds: 300),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _counter++;
              });
              widget.changerPlus();
            },
            borderRadius: BorderRadius.circular(180),
            child: Image.asset(
              'assets/images/image.webp',
              width: 250,
              // Ekranda 250 logical px. 3x DPI da bu 750 fizik piksel —
              // undan kattasini dekod qilish bekor xotira va bekor vaqt.
              // Asl PNG 2500x2500 edi, ya'ni 10x ortiqcha.
              cacheWidth: 750,
            ),
          ),
        ],
      ),
    );
  }
}
