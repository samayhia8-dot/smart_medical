import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_medication_system/screens/patient/Patient_Post.dart';
import 'package:smart_medication_system/screens/patient/patient_profile.dart';
import 'package:smart_medication_system/screens/patient/patient_settings.dart';
import 'package:smart_medication_system/screens/patient/patient_translator.dart';
import 'patient_dashboard.dart';

class PatientMainScreen extends StatefulWidget {
  const PatientMainScreen({super.key});

  @override
  State<PatientMainScreen> createState() => _PatientMainScreenState();
}

class _PatientMainScreenState extends State<PatientMainScreen> {
  int _currentIndex = 0;
  static const kTeal = Color(0xFF009C9C);
  static const kBlue = Color(0xFF0A5BA5);

  final List<Widget> _pages = [
    PatientDashboard(),
    posts(),
    PatientProfileScreen(),
    PatientSettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserLang();
  }

  Future<void> _loadUserLang() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString('patient_lang_$uid') ?? 'en';
    if (PatientTranslator.lang.value != savedLang) {
      PatientTranslator.lang.value = savedLang;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: PatientTranslator.lang,
      builder: (context, currentLang, child) {
        return FutureBuilder(
          future: PatientTranslator.load(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator(color: kTeal)),
              );
            }
            return Directionality(
              textDirection: currentLang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              child: Scaffold(
                body: _pages[_currentIndex],
                bottomNavigationBar: BottomNavigationBar(
                  currentIndex: _currentIndex,
                  type: BottomNavigationBarType.fixed,
                  backgroundColor: Colors.white,
                  selectedItemColor: kTeal,
                  unselectedItemColor: kBlue,
                  selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  unselectedLabelStyle: const TextStyle(fontSize: 11),
                  onTap: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  items: [
                    BottomNavigationBarItem(icon: const Icon(Icons.home), label: 'home'.tr()),
                    BottomNavigationBarItem(icon: const Icon(Icons.description_outlined), label: 'medical_posts'.tr()),
                    BottomNavigationBarItem(icon: const Icon(Icons.person_outline), label: 'profile'.tr()),
                    BottomNavigationBarItem(icon: const Icon(Icons.settings), label: 'settings'.tr()),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
