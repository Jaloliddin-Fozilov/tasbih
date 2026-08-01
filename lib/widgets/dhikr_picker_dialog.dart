import 'package:flutter/material.dart';

import '../models/dhikr.dart';
import '../state/tasbih_controller.dart';

/// Zikr tanlash dialogi.
///
/// `main.dart:161-221` dagi `selectText` ning o'rnini bosadi.
///
/// Diqqat: ichkaridagi `Column` da `mainAxisSize` ataylab berilmagan
/// (ya'ni `MainAxisSize.max`). Uni `min` ga o'zgartirish dialog balandligini
/// o'zgartiradi — 2021-yilgi ko'rinish shunday edi.
Future<void> showDhikrPicker({
  required BuildContext context,
  required TasbihController controller,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int index = 0; index < DhikrCatalog.all.length; index++)
              Container(
                padding: const EdgeInsets.all(4.0),
                width: double.infinity,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.black, width: 1.5),
                  ),
                ),
                child: InkWell(
                  onTap: () {
                    controller.selectDhikr(index);
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(DhikrCatalog.all[index].text),
                ),
              ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('YOPISH'),
          ),
        ],
      );
    },
  );
}
