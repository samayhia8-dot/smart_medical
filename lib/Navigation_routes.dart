import 'package:flutter/material.dart';
import 'package:smart_medication_system/screens/chatai_screen.dart';
import 'package:smart_medication_system/screens/doctor/Doctor_Post.dart';
import 'package:smart_medication_system/screens/doctor/doctor_emergency_screen.dart';
import 'package:smart_medication_system/screens/doctor/doctor_profile.dart';
import 'package:smart_medication_system/screens/doctor/doctor_settings.dart';
import 'package:smart_medication_system/screens/login/doctor_login.dart';
import 'package:smart_medication_system/screens/login/doctor_registration.dart';
import 'package:smart_medication_system/screens/login/patient_login.dart';
import 'package:smart_medication_system/screens/login/patient_registration_screen.dart';
import 'package:smart_medication_system/screens/messages_screen.dart';
import 'package:smart_medication_system/screens/notifications_screen.dart';
import 'package:smart_medication_system/screens/patient/Patient_Post.dart';
import 'package:smart_medication_system/screens/patient/patient_bottom_navigation.dart';
import 'package:smart_medication_system/screens/patient/patient_emergency_screen.dart';
import 'package:smart_medication_system/screens/patient/patient_settings.dart';
import 'package:smart_medication_system/screens/welcome/role_selection_screen.dart';
import 'package:smart_medication_system/screens/welcome/splash.dart';
import 'screens/doctor/BottomNavigation.dart';
import 'screens/patient/my_doctor.dart';

final Map<String, WidgetBuilder> navigationRoutes = {
  '/': (context) => Splash(),
  '/roleSelection': (context) => const RoleSelectionScreen(),
  '/patientRegistration': (context) => const PatientRegistrationScreen(),
  '/doctorRegistration': (context) => const DoctorRegistrationScreen(),
  '/patientLogin': (context) => const PatientLoginScreen(),
  '/doctorLogin': (context) => const DoctorLoginScreen(),
  '/messages': (context) => MessagesScreen(),
  '/patientHome': (context) => PatientMainScreen(),
  //'/doctorHome': (context) => const MainScreen(),
  '/myDoctor': (context) => const MyDoctorScreen(),
  '/Posts': (context) => DoctorPost(),
  '/PatientPosts': (context) => posts(),
  '/AI': (context) => Chatai(),
  '/Emergency': (context) => const PatientEmergencyScreen(),
  '/DoctorEmergency': (context) => const DoctorEmergencyScreen(),
  '/setting': (context) => const DoctorSettingsScreen(),
  '/patientSetting': (context) => const PatientSettingsScreen(),
  '/doctorprofile': (context) => DoctorProfileScreen(),
  '/DoctorDashboard': (context) => MainScreen(),
  '/notifications': (context) => const NotificationsScreen(),
};
