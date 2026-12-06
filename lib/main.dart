
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_medication_system/firebase_options.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:smart_medication_system/services/API/apiposts_Service.dart';
import 'Cubit/post_cubit.dart';
import 'Navigation_routes.dart';

import 'package:smart_medication_system/screens/patient_profile_screen.dart';
import 'package:smart_medication_system/screens/doctor_profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
    await GoogleSignIn.instance.initialize(
    serverClientId: '989141674080-kd9v8da3f9sm94q1bhalst9emneabd8q.apps.googleusercontent.com',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PostCubit(PostsApiService()),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        routes: {
          ...navigationRoutes,

          // Profiles
          '/patientProfile': (context) => const PatientProfileScreen(),
          '/doctorProfile': (context) => const DoctorProfileScreen(),
        },
      ),
    );
  }
}
