import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/methods/api.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/widget/auth_layout.dart';
import 'package:flutter_application_1/widget/auth_field.dart';
import 'package:flutter_application_1/widget/auth_button.dart';
import 'package:flutter_application_1/screens/auth/login.dart';
import 'package:flutter_application_1/screens/home.dart';

class Register extends StatefulWidget {
  const Register({super.key});

  @override
  State<Register> createState() => RegisterState();
}

class RegisterState extends State<Register> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final emailFocus = FocusNode();
  final passFocus = FocusNode();
  bool isLoading = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    emailFocus.dispose();
    passFocus.dispose();
    super.dispose();
  }

  // Ambil pesan error pertama dari validasi Laravel (status 422)
  String _pesanError(dynamic response, String bawaan) {
    if (response is Map) {
      final errors = response['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final pertama = errors.values.first;
        if (pertama is List && pertama.isNotEmpty) {
          return pertama.first.toString();
        }
      }
      if (response['message'] != null) return response['message'].toString();
    }
    return bawaan;
  }

  void registerUser() async {
    FocusScope.of(context).unfocus();

    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.trim().isEmpty) {
      showAppSnack(context, 'Lengkapi nama, email, dan password.');
      return;
    }
    if (password.text.trim().length < 8) {
      showAppSnack(context, 'Password minimal 8 karakter.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final result = await API().postRequest(route: '/register', data: {
        "name": name.text.trim(),
        "email": email.text.trim(),
        "password": password.text.trim(),
      });
      final response = jsonDecode(result.body);

      if (!mounted) return;
      setState(() => isLoading = false);

      final berhasil =
          (result.statusCode == 200 || result.statusCode == 201) &&
              (response['status'] == 200 || response['status'] == 201);

      if (!berhasil) {
        showAppSnack(context, _pesanError(response, 'Akun belum bisa dibuat.'));
        return;
      }

      if (response['token'] != null) {
        final pref = await SharedPreferences.getInstance();
        await pref.setInt('user_id', response['user']['id']);
        await pref.setString('name', response['user']['name'] ?? '');
        await pref.setString('email', response['user']['email'] ?? '');
        await pref.setString('token', response['token']);

        if (!mounted) return;
        showAppSnack(context, response['message'] ?? 'Akun berhasil dibuat.');
        Navigator.of(context).pushReplacement(fadeRoute(const Home()));
      } else {
        showAppSnack(
            context, response['message'] ?? 'Akun dibuat. Silakan masuk.');
        Navigator.of(context).pushReplacement(fadeRoute(const Login()));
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
      isLogin: false,
      greeting: 'Bergabung bersama kami',
      title: 'Daftar',
      subtitle: 'Isi data berikut untuk membuat akun',
      onSwitch: () =>
          Navigator.of(context).pushReplacement(fadeRoute(const Login())),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthField(
            label: 'Nama lengkap',
            hint: 'Nama kamu',
            icon: Icons.person_outline,
            controller: name,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => emailFocus.requestFocus(),
          ),
          const SizedBox(height: 18),
          AuthField(
            label: 'Email',
            hint: 'nama@email.com',
            icon: Icons.email_outlined,
            controller: email,
            focusNode: emailFocus,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => passFocus.requestFocus(),
          ),
          const SizedBox(height: 18),
          AuthField(
            label: 'Password',
            hint: 'Minimal 8 karakter',
            icon: Icons.lock_outline,
            controller: password,
            focusNode: passFocus,
            isPassword: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => isLoading ? null : registerUser(),
          ),
          const SizedBox(height: 32),
          AuthButton(
              text: 'Daftar', onPressed: registerUser, isLoading: isLoading),
        ],
      ),
    );
  }
}