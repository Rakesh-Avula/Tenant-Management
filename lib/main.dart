import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:tennent_management/router.dart';
import 'package:tennent_management/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize environment and Firebase
  await Firebase.initializeApp(
      options: const FirebaseOptions(
          apiKey: "AIzaSyBua63F_-iTxZRSJCxqcABLIQ-6-6pe1hc",
          authDomain: "tennent-management.firebaseapp.com",
          projectId: "tennent-management",
          storageBucket: "tennent-management.firebasestorage.app",
          messagingSenderId: "778404402998",
          appId: "1:778404402998:web:26ca3a7b92828b5a2b8597",
          measurementId: "G-7KWWLV13KE"));
  // Enable clean URL strategy for Flutter web routing
  setUrlStrategy(PathUrlStrategy());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'TenantFlow - Smart Property Management',
      theme: AppTheme.lightTheme,
      routerConfig: AppRouter.router, // Use the GoRouter configuration
    );
  }
}
