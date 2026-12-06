import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isSigningIn = true;
      _errorMessage = null;
    });

    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (!mounted) return;

      if (account == null) {
        setState(() {
          _isSigningIn = false;
          _errorMessage = 'هیچ حساب گوگلی انتخاب نشد.';
        });
        return;
      }

      setState(() {
        _isSigningIn = false;
        _connectedEmail = account.email;
      });

      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;

      Navigator.pushReplacementNamed(
        context,
        '/home',
        arguments: {
          'email': account.email,
          'displayName': account.displayName ?? 'کاربر گوگل',
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSigningIn = false;
        _errorMessage =
            'اتصال گوگل در این بیلد کامل نیست ($e). SHA-1 را در Firebase ثبت کن.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // دکمه ورود با حساب گوگل در بالای صفحه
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
                      'متصل شد به: $_connectedEmail',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF1B5E20),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _errorMessage!,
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
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/home'),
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
