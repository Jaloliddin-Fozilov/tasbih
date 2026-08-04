import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';

class LanguageItem extends StatelessWidget {
  final String languageName;
  final String imageUrl;
  final String languageCode;
  final String countryCode;
  const LanguageItem({
    Key? key,
    required this.languageName,
    required this.imageUrl,
    required this.languageCode,
    required this.countryCode,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: SizedBox(
        width: 36,
        height: 36,
        child: CircleAvatar(
          // Bayroq 36 logical px da chiziladi — 3x DPI da 108 fizik piksel.
          // Asl PNG'lar 512x512 edi, ya'ni har biri 1 MB ga dekod bo'lardi,
          // beshtasi birga 4 MB. ResizeImage buni 144 px bilan cheklaydi.
          backgroundImage: ResizeImage(
            AssetImage(imageUrl),
            width: 144,
            policy: ResizeImagePolicy.fit,
          ),
        ),
      ),
      title: Text(languageName),
      onTap: () async {
        MyApp.of(context)!.setLocale(Locale.fromSubtags(
            languageCode: languageCode, countryCode: countryCode));
        SharedPreferences prefs = await SharedPreferences.getInstance();

        prefs.setBool('languageSelected', true);
        prefs.setString('languageCode', languageCode);
        prefs.setString('countryCode', countryCode.toString());

        Navigator.of(context).pop();
      },
    );
  }
}
