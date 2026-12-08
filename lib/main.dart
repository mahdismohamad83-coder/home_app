import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'screens/home_map_screen.dart';
import 'screens/login_screen.dart';

const FirebaseOptions kAndroidFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyBM5AOBjuCPphWnCEtIlssWE2lyBVHnE5k',
  appId: '1:274305667403:android:b4b11f737cd4b7cb20113e',
  messagingSenderId: '274305667403',
  projectId: 'kojastapp-c5512',
  storageBucket: 'kojastapp-c5512.firebasestorage.app',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  bool firebaseReady = false;

  try {
    await Firebase.initializeApp(options: kAndroidFirebaseOptions);
    firebaseReady = true;
  } catch (_) {
    firebaseReady = false;
  }

  runApp(KojastApp(firebaseReady: firebaseReady));
}

class KojastApp extends StatelessWidget {
  final bool firebaseReady;

  const KojastApp({
    super.key,
    required this.firebaseReady,
  });

  @override
  Widget build(BuildContext context) {
    Widget startScreen = const LoginScreen();

    if (firebaseReady) {
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          startScreen = HomeMapScreen(userEmail: currentUser.email);
        }
      } catch (_) {
        startScreen = const LoginScreen();
      }
    }

    return MaterialApp(
      title: 'خانه من',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Calibri',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14284B)),
        useMaterial3: true,
      ),
      home: startScreen,
    );
  }
}
