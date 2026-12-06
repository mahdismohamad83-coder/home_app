import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/home_map_screen.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  runApp(const KojastApp());
}

class KojastApp extends StatelessWidget {
  const KojastApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'خانه من',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Calibri',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14284B)),
        useMaterial3: true,
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final user = snapshot.data;
          if (user != null) {
            return HomeMapScreen(userEmail: user.email);
          }
          return const LoginScreen();
        },
      ),
    );
  }
}
