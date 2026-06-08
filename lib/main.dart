import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // <-- 1. Import Firebase Auth

import 'screens/welcome/welcome.dart'; // Verify this path matches your structure
import 'screens/dashboard/dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Promodoor',
      theme: ThemeData(
        fontFamily: 'Geist',
      ),
      // 2. Replace the static 'home:' with this StreamBuilder
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {

          // While Firebase is checking the device for a saved login token, show a quick loader
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Color(0xFF121520), // Matches AppColors.background
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF6B66FF)),
              ),
            );
          }

          // If Firebase found a saved user, send them straight to the Dashboard!
          if (snapshot.hasData) {
            return const DashboardScreen();
          }

          // If no user was found (or they logged out), show the Welcome Screen
          return const WelcomeScreen();
        },
      ),
    );
  }
}