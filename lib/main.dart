import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

// Screens
import 'screens/welcome_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/client/client_shell.dart';
import 'screens/collector/collector_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const WasteWiseApp());
}

class WasteWiseApp extends StatelessWidget {
  const WasteWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WasteWise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'WorkSans',
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        // Public Screens
        '/': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),

        // Client Shell Tabs
        '/client_dashboard': (context) => const ClientShell(initialIndex: 0),
        '/history': (context) => const ClientShell(initialIndex: 1),
        '/profile': (context) => const ClientShell(initialIndex: 2),

        // Collector Shell Tabs
        '/collector_dashboard': (context) => const CollectorShell(initialIndex: 0),
        '/collector_pickups': (context) => const CollectorShell(initialIndex: 1),
        '/collector_profile': (context) => const CollectorShell(initialIndex: 2),
      },
    );
  }
}
