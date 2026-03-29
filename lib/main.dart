// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:room/constants/app_colors.dart' show AppColors;
import 'package:room/pages/login_page.dart' show LoginPage;
import 'package:room/pages/register_page.dart' show RegisterPage;
import 'package:room/pages/profile_setup_page.dart' show ProfileSetupPage;
import 'package:room/pages/room_page.dart' show RoomPage;
import 'package:room/pages/navigation_page.dart' show NavigationPage;

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Room',
      debugShowCheckedModeBanner: false,

      // Thème clair
      theme: ThemeData(
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.surfaceLight,
          onPrimary: AppColors.onPrimary,
          onSecondary: AppColors.onSecondary,
          onSurface: AppColors.onSurfaceLight,
        ),
        scaffoldBackgroundColor: AppColors.backgroundLight,
        useMaterial3: true,
      ),

      // Thème sombre
      darkTheme: ThemeData(
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primaryDark,
          secondary: AppColors.secondaryDark,
          surface: AppColors.surfaceDark,
          onPrimary: AppColors.onPrimaryDark,
          onSecondary: AppColors.onSecondaryDark,
          onSurface: AppColors.onSurfaceDark,
        ),
        scaffoldBackgroundColor: AppColors.backgroundDark,
        useMaterial3: true,
      ),

      themeMode: ThemeMode.system,

      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData) {
            // Utilisateur connecté -> NavigationPage
            return const NavigationPage();
          }
          // Non connecté -> Login
          return const LoginPage();
        },
      ),

      //Toutes les Routes
      routes: {
        LoginPage.routeName: (_) => const LoginPage(),
        RegisterPage.routeName: (_) => const RegisterPage(),
        ProfileSetupPage.routeName: (_) => const ProfileSetupPage(),
        RoomPage.routeName: (_) => const RoomPage(),
        NavigationPage.routeName: (_) => const NavigationPage(),
      },
    );
  }
}
