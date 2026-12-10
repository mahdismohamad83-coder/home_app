import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_map_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  bool _isSigningIn = false;
  String? _errorMessage;
  String? _connectedEmail;

  Future<void> _goToHome({String? email}) async {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeMapScreen(userEmail: email),
      ),
    );
  }

  Future<void> _ensureFirebaseSession() async {
    try {
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
    } catch (_) {}
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isSigningIn) return;
    setState(() {
      _isSigningIn = true;
      _errorMessage = null;
    });

    try {
      // اگر نشست قبلی باز مانده بود، اول خارج می‌کنیم تا پنجره انتخاب حساب نمایش داده شود
      try {
        await _googleSignIn.signOut();
      } catch (_) {}

      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (!mounted) return;

      if (account == null) {
        setState(() {
          _isSigningIn = false;
          _errorMessage = 'هیچ حساب گوگلی انتخاب نشد.';
        });
        return;
      }

      try {
        final GoogleSignInAuthentication googleAuth =
            await account.authentication;
        if (googleAuth.idToken != null || googleAuth.accessToken != null) {
          final credential = GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          );
          await FirebaseAuth.instance.signInWithCredential(credential);
        } else {
          await _ensureFirebaseSession();
        }
      } catch (_) {
        await _ensureFirebaseSession();
      }

      if (!mounted) return;
      final String userEmail = account.email;

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_user_email', userEmail);
      } catch (_) {}

      setState(() {
        _isSigningIn = false;
        _connectedEmail = userEmail;
      });

      await Future.delayed(const Duration(milliseconds: 200));
      await _goToHome(email: userEmail);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSigningIn = false;
        _errorMessage = 'خطا در ورود گوگل: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String safeError = _errorMessage ?? '';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                    border: Border.all(color: const Color(0xFFE0E4F5)),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _isSigningIn ? null : _handleGoogleSignIn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1E2235),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFD6DBE8)),
                      ),
                    ),
                    icon: _isSigningIn
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.g_mobiledata_rounded,
                            size: 28, color: Color(0xFFEA4335)),
                    label: Text(
                      _isSigningIn
                          ? 'در حال باز کردن حساب‌های گوگل...'
                          : 'ورود با حساب گوگل',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                if (_connectedEmail != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'متصل شد به: ${_connectedEmail ?? ''}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF1B5E20),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],

                if (safeError.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      safeError,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFB71C1C),
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],

                const Spacer(),

                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE0B2),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                              color: const Color(0xFFF57C00), width: 2.5),
                        ),
                        child: const Icon(
                          Icons.cottage_rounded,
                          size: 62,
                          color: Color(0xFFE65100),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'خانه من',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F2430),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'با حساب گوگل وارد شو و به نقشه وسایل خانه دسترسی داشته باش',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF636B7E),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                TextButton(
                  onPressed: () async {
                    await _ensureFirebaseSession();
                    await _goToHome();
                  },
                  child: const Text('ورود مهمان'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
