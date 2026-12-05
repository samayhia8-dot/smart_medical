import 'package:cloud_firestore/cloud_firestore.dart';

class Keys {
  static String gnews = '977051a6669ff82be3a54d326fbfce30';
  static String gemini = '';

  static Future<void> load() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('config')
          .doc('keys')
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data['gnewsKey'] != null && data['gnewsKey'].toString().trim().isNotEmpty) {
          gnews = data['gnewsKey'].toString().trim();
        }
        if (data['geminiKey'] != null && data['geminiKey'].toString().trim().isNotEmpty) {
          gemini = data['geminiKey'].toString().trim();
        }
      }
    } catch (e) {
      print('Keys.load error: $e');
    }
  }
}
