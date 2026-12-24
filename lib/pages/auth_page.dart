
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _auth = AuthService();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _otp = TextEditingController();

  bool _login = true;
  bool _phoneMode = false;
  bool _loading = false;
  bool _hidePassword = true;

  String? _verificationId;
  int? _resendToken;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  String _formatPhone(String value) {
    String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('880')) return '+$digits';
    if (digits.startsWith('0')) return '+88$digits';
    return '+880$digits';
  }

  Future<void> _emailSubmit() async {
    setState(() => _loading = true);
    try {
      if (_login) {
        await _auth.login(
          email: _email.text.trim(),
          password: _password.text,
        );
      } else {
        await _auth.register(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'লগইন করা যায়নি।');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendOtp({bool resend = false}) async {
    final digits = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (!(digits.length == 11 && digits.startsWith('01') ||
        digits.length == 13 && digits.startsWith('8801'))) {
      _message('সঠিক বাংলাদেশি মোবাইল নম্বর লিখুন।');
      return;
    }

    setState(() => _loading = true);

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: _formatPhone(_phone.text),
        timeout: const Duration(seconds: 60),
        forceResendingToken: resend ? _resendToken : null,

        verificationCompleted: (credential) async {
          await _signInPhone(credential);
        },

        verificationFailed: (error) {
          if (mounted) setState(() => _loading = false);
          _message(error.message ?? 'OTP পাঠানো যায়নি।');
        },

        codeSent: (verificationId, resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _loading = false;
          });
          _message('আপনার মোবাইলে OTP পাঠানো হয়েছে।');
        },

        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      _message('OTP পাঠাতে সমস্যা হয়েছে: $e');
    }
  }

  Future<void> _verifyOtp() async {
    if (_verificationId == null || _otp.text.trim().length != 6) {
      _message('৬ সংখ্যার OTP লিখুন।');
      return;
    }

    setState(() => _loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _otp.text.trim(),
      );
      await _signInPhone(credential);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _loading = false);
      _message(e.message ?? 'OTP সঠিক নয়।');
    }
  }

  Future<void> _signInPhone(PhoneAuthCredential credential) async {
    try {
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'মোবাইল লগইন ব্যর্থ হয়েছে।');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF087B56);

    return Scaffold(
      appBar: AppBar(
        title: Text(_login ? 'লগইন' : 'নিবন্ধন'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.favorite, color: green, size: 55),
            const SizedBox(height: 15),
            const Text(
              'বিবাহ সন্ধান',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: green,
              ),
            ),
            const SizedBox(height: 25),

            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('ইমেইল')),
                ButtonSegment(value: true, label: Text('মোবাইল')),
              ],
              selected: {_phoneMode},
              onSelectionChanged: (value) {
                setState(() {
                  _phoneMode = value.first;
                  _verificationId = null;
                  _otp.clear();
                });
              },
            ),

            const SizedBox(height: 20),

            if (!_phoneMode) ...[
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'ইমেইল ঠিকানা',
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _password,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  labelText: 'পাসওয়ার্ড',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(_hidePassword
                        ? Icons.visibility
                        : Icons.visibility_off),
                    onPressed: () => setState(
                      () => _hidePassword = !_hidePassword,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _loading ? null : _emailSubmit,
                style: FilledButton.styleFrom(backgroundColor: green),
                child: Text(_login ? 'ইমেইল দিয়ে লগইন' : 'ইমেইলে নিবন্ধন'),
              ),
            ] else ...[
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'মোবাইল নম্বর',
                  hintText: '01XXXXXXXXX',
                  prefixIcon: Icon(Icons.phone_android),
                ),
              ),
              const SizedBox(height: 15),

              if (_verificationId == null)
                FilledButton(
                  onPressed: _loading ? null : () => _sendOtp(),
                  style: FilledButton.styleFrom(backgroundColor: green),
                  child: const Text('SMS OTP পাঠান'),
                )
              else ...[
                TextField(
                  controller: _otp,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'SMS-এ পাওয়া OTP লিখুন',
                    prefixIcon: Icon(Icons.sms),
                  ),
                ),
                FilledButton(
                  onPressed: _loading ? null : _verifyOtp,
                  style: FilledButton.styleFrom(backgroundColor: green),
                  child: const Text('OTP যাচাই করুন'),
                ),
                TextButton(
                  onPressed: _loading ? null : () => _sendOtp(resend: true),
                  child: const Text('আবার OTP পাঠান'),
                ),
              ],
            ],

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),

            TextButton(
              onPressed: _loading
                  ? null
                  : () => setState(() {
                        _login = !_login;
                        _verificationId = null;
                        _otp.clear();
                      }),
              child: Text(_login
                  ? 'নতুন অ্যাকাউন্ট খুলুন'
                  : 'আগে অ্যাকাউন্ট থাকলে লগইন করুন'),
            ),

            const Text(
              'শুধুমাত্র ১৮ বছর বা তার বেশি বয়সীদের জন্য।',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
