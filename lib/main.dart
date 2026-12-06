import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/home_map_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HomeFinderApp());
}

class HomeFinderApp extends StatelessWidget {
  const HomeFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Home Finder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF5C6BC0),
        scaffoldBackgroundColor: const Color(0xFFF8F9FE),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeMapScreen(),
      },
    );
  }
}
