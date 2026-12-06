import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:translator/translator.dart';

class PatientTranslator {
  static final ValueNotifier<String> lang = ValueNotifier<String>('en');
  static Map<String, Map<String, String>> _allStrings = {};
  static final GoogleTranslator _googleTranslator = GoogleTranslator();

  static Future<void> init() async {
    try {
      String arString = await rootBundle.loadString('assets/translations/patient/ar.json');
      Map<String, dynamic> arMap = json.decode(arString);
      _allStrings['ar'] = arMap.map((key, value) => MapEntry(key, value.toString()));

      String enString = await rootBundle.loadString('assets/translations/patient/en.json');
      Map<String, dynamic> enMap = json.decode(enString);
      _allStrings['en'] = enMap.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      print('Error loading patient translations: $e');
    }
  }

  static Future<void> load() async {
    await init();
  }

  static String translate(String key) {
    final currentLang = lang.value;
    return _allStrings[currentLang]?[key] ?? _allStrings['en']?[key] ?? key;
  }

  static Widget translateApiText(String text, {TextStyle? style, TextAlign? textAlign}) {
    if (lang.value == 'en' || text.isEmpty) {
      return Text(text, style: style, textAlign: textAlign);
    }

    return FutureBuilder<Translation>(
      future: _googleTranslator.translate(text, to: 'ar'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Text(text, style: style?.copyWith(color: style?.color?.withOpacity(0.3)), textAlign: textAlign);
        }
        return Text(snapshot.data?.text ?? text, style: style, textAlign: textAlign);
      },
    );
  }
}

extension PatientTranslateExtension on String {
  String tr() => PatientTranslator.translate(this);

  Widget trApi({TextStyle? style, TextAlign? textAlign}) {
    return PatientTranslator.translateApiText(this, style: style, textAlign: textAlign);
  }
}
