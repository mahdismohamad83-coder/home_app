import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/home_map_screen.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? initError;
  bool firebaseReady = false;

  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    initError = e.toString();
    firebaseReady = false;
  }

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  runApp(
    KojastApp(
      firebaseReady: firebaseReady,
      initError: initError,
    ),
  );
}

class KojastApp extends StatelessWidget {
  final bool firebaseReady;
  final String? initError;

  const KojastApp({
    super.key,
    required this.firebaseReady,
    this.initError,
  });

  @override
  Widget build(BuildContext context) {
    Widget startScreen;

    if (initError != null && !firebaseReady) {
      startScreen = Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Text(
                'خطای راه‌اندازی Firebase:\n$initError',
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: Colors.red, fontSize: 14),
              ),
            ),
          ),
        ),
      );
    } else {
      startScreen = const LoginScreen();
      if (firebaseReady) {
        try {
          final currentUser = FirebaseAuth.instance.currentUser;
          if (currentUser != null) {
            startScreen = HomeMapScreen(userEmail: currentUser.email);
          }
        } catch (e) {
          startScreen = Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('خطای بررسی کاربر:\n$e'),
              ),
            ),
          );
        }
      }
    }

    return MaterialApp(
      title: 'خانه من',
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        ErrorWidget.builder = (FlutterErrorDetails errorDetails) {
          return Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: Text(
                    'خطای رندر صفحه:\n${errorDetails.exceptionAsString()}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),
              ),
            ),
          );
        };
        return child ?? const SizedBox.shrink();
      },
      theme: ThemeData(
        fontFamily: 'Calibri',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14284B)),
        useMaterial3: true,
      ),
      home: startScreen,
    );
  }
}
