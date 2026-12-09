import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/methods/api.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/widget/auth_layout.dart';
import 'package:flutter_application_1/widget/auth_field.dart';
import 'package:flutter_application_1/widget/auth_button.dart';
import 'package:flutter_application_1/screens/auth/register.dart';
import 'package:flutter_application_1/screens/home.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => LoginState();
}

class LoginState extends State<Login> {
  final email = TextEditingController();
  final password = TextEditingController();
  final passFocus = FocusNode();
  bool isLoading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    passFocus.dispose();
    super.dispose();
  }

  String get _sapaan {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void loginUser() async {
    FocusScope.of(context).unfocus();

    if (email.text.trim().isEmpty || password.text.trim().isEmpty) {
      showAppSnack(context, 'Isi email dan password dulu.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final result = await API().postRequest(route: '/login', data: {
        "email": email.text.trim(),
        "password": password.text.trim(),
      });
      final response = jsonDecode(result.body);

      if (!mounted) return;
      setState(() => isLoading = false);

      if (result.statusCode == 200 && response['status'] == 200) {
        final pref = await SharedPreferences.getInstance();
        await pref.setInt('user_id', response['user']['id']);
        await pref.setString('name', response['user']['name'] ?? '');
        await pref.setString('email', response['user']['email'] ?? '');
        await pref.setString('token', response['token']);

        if (!mounted) return;
        showAppSnack(context, response['message'] ?? 'Berhasil masuk.');
        Navigator.of(context).pushReplacement(fadeRoute(const Home()));
      } else {
        showAppSnack(
            context, response['message'] ?? 'Email atau password salah.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showAppSnack(context,
          'Tidak bisa terhubung ke server. Cek koneksi lalu coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      isLogin: true,
      greeting: _sapaan,
      title: 'Masuk',
      subtitle: 'Lanjutkan merawat tanamanmu',
      onSwitch: () =>
          Navigator.of(context).pushReplacement(fadeRoute(const Register())),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthField(
            label: 'Email',
            hint: 'nama@email.com',
            icon: Icons.email_outlined,
            controller: email,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => passFocus.requestFocus(),
          ),
          const SizedBox(height: 18),
          AuthField(
            label: 'Password',
            hint: 'Masukkan password',
            icon: Icons.lock_outline,
            controller: password,
            focusNode: passFocus,
            isPassword: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => isLoading ? null : loginUser(),
          ),
          const SizedBox(height: 32),
          AuthButton(text: 'Masuk', onPressed: loginUser, isLoading: isLoading),
        ],
      ),
    );
  }
}