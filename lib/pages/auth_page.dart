
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthService();

  bool _login = true;
  bool _loading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      if (_login) {
        await _auth.login(
          email: _email.text,
          password: _password.text,
        );
      } else {
        await _auth.register(
          email: _email.text,
          password: _password.text,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_login
              ? 'সফলভাবে লগইন হয়েছে।'
              : 'অ্যাকাউন্ট তৈরি হয়েছে।'),
        ),
      );
      Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message = 'আবার চেষ্টা করুন।';
      if (e.code == 'email-already-in-use') {
        message = 'এই ইমেইলে আগে থেকেই অ্যাকাউন্ট আছে।';
      } else if (e.code == 'weak-password') {
        message = 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের দিন।';
      } else if (e.code == 'invalid-email') {
        message = 'সঠিক ইমেইল লিখুন।';
      } else if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        message = 'ইমেইল অথবা পাসওয়ার্ড সঠিক নয়।';
      } else {
        message = e.message ?? message;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সমস্যা হয়েছে। আবার চেষ্টা করুন।')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();

    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('আগে সঠিক ইমেইল লিখুন।')),
      );
      return;
    }

    try {
      await _auth.resetPassword(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('পাসওয়ার্ড রিসেটের ইমেইল পাঠানো হয়েছে।'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ইমেইল পাঠানো যায়নি।')),
      );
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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.favorite, color: green, size: 55),
                const SizedBox(height: 12),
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
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ইমেইল ঠিকানা',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    if (value == null || !value.contains('@')) {
                      return 'সঠিক ইমেইল লিখুন';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    labelText: 'পাসওয়ার্ড',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _hidePassword = !_hidePassword,
                      ),
                      icon: Icon(_hidePassword
                          ? Icons.visibility
                          : Icons.visibility_off),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.length < 6) {
                      return 'কমপক্ষে ৬ অক্ষরের পাসওয়ার্ড দিন';
                    }
                    return null;
                  },
                ),
                if (_login)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _loading ? null : _forgotPassword,
                      child: const Text('পাসওয়ার্ড ভুলে গেছেন?'),
                    ),
                  ),
                const SizedBox(height: 15),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                    padding: const EdgeInsets.all(15),
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(_login ? 'লগইন করুন' : 'নিবন্ধন করুন'),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() => _login = !_login),
                  child: Text(
                    _login
                        ? 'নতুন অ্যাকাউন্ট খুলুন'
                        : 'আগে অ্যাকাউন্ট থাকলে লগইন করুন',
                  ),
                ),
                const Text(
                  'শুধুমাত্র ১৮ বছর বা তার বেশি বয়সীদের জন্য।',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
