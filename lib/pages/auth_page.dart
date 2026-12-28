
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  bool _login = true;
  bool _loading = false;
  bool _hidePassword = true;

  static const _savedEmailKey = 'saved_login_email';

  @override
  void initState() {
    super.initState();
    _loadSavedEmail();
  }

  Future<void> _loadSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString(_savedEmailKey);
      if (!mounted || savedEmail == null || savedEmail.isEmpty) return;
      _email.text = savedEmail;
    } catch (_) {
      // Email remembering is optional; login must remain available if storage fails.
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;

    if (email.isEmpty || password.isEmpty) {
      _message('ইমেইল ও পাসওয়ার্ড লিখুন।');
      return;
    }

    if (!_login && password.length < 6) {
      _message('পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে।');
      return;
    }

    setState(() => _loading = true);

    try {
      if (_login) {
        await _auth.login(
          email: email,
          password: password,
        );
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_savedEmailKey, email);
        } catch (_) {
          // Do not block a successful Firebase login if local saving fails.
        }
      } else {
        await _auth.register(
          email: email,
          password: password,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'user-not-found':
          message = 'এই ইমেইলে কোনো অ্যাকাউন্ট পাওয়া যায়নি।';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          message = 'ইমেইল অথবা পাসওয়ার্ড সঠিক নয়।';
          break;
        case 'email-already-in-use':
          message = 'এই ইমেইলে আগে থেকেই অ্যাকাউন্ট রয়েছে।';
          break;
        case 'weak-password':
          message = 'আরও শক্তিশালী পাসওয়ার্ড দিন।';
          break;
        case 'invalid-email':
          message = 'সঠিক ইমেইল ঠিকানা লিখুন।';
          break;
        case 'network-request-failed':
          message = 'ইন্টারনেট সংযোগ পরীক্ষা করুন।';
          break;
        default:
          message = e.message ?? 'কাজটি সম্পন্ন করা যায়নি।';
      }

      _message(message);
    } catch (e) {
      _message('সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();

    if (email.isEmpty) {
      _message('আগে আপনার ইমেইল ঠিকানা লিখুন।');
      return;
    }

    setState(() => _loading = true);

    try {
      await _auth.resetPassword(email);
      _message('পাসওয়ার্ড পরিবর্তনের লিংক ইমেইলে পাঠানো হয়েছে।');
    } on FirebaseAuthException catch (e) {
      _message(e.message ?? 'লিংক পাঠানো যায়নি।');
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

            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'ইমেইল ঠিকানা',
                prefixIcon: Icon(Icons.email),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _password,
              obscureText: _hidePassword,
              decoration: InputDecoration(
                labelText: 'পাসওয়ার্ড',
                prefixIcon: const Icon(Icons.lock),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: () {
                    setState(() => _hidePassword = !_hidePassword);
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),

            FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: green,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                _login ? 'ইমেইল দিয়ে লগইন' : 'ইমেইলে নিবন্ধন',
              ),
            ),

            if (_login)
              TextButton(
                onPressed: _loading ? null : _forgotPassword,
                child: const Text('পাসওয়ার্ড ভুলে গেছেন?'),
              ),

            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      setState(() {
                        _login = !_login;
                      });
                    },
              child: Text(
                _login
                    ? 'নতুন অ্যাকাউন্ট খুলুন'
                    : 'আগে অ্যাকাউন্ট থাকলে লগইন করুন',
              ),
            ),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),

            const SizedBox(height: 12),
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
