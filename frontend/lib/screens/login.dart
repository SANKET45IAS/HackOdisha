import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart'; // 👈 import BACKEND_URL

class LoginScreen extends StatefulWidget {
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool loading = false;

  _register() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (email.isEmpty) return;

    setState(() => loading = true);

    final resp = await http.post(
      Uri.parse('$BACKEND_URL/api/user/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email}),
    );

    setState(() => loading = false);

    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      final sp = await SharedPreferences.getInstance();
      await sp.setString('userId', data['_id']);
      await sp.setString('email', data['email']);
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      final data = jsonDecode(resp.body);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${data['error'] ?? resp.statusCode}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Sign in / Register')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(children: [
          TextField(
              controller: _name,
              decoration: InputDecoration(labelText: 'Name (optional)')),
          SizedBox(height: 8),
          TextField(
            controller: _email,
            decoration: InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
          ),
          SizedBox(height: 16),
          ElevatedButton(
            onPressed: _register,
            child: loading
                ? CircularProgressIndicator(color: Colors.white)
                : Text('Continue'),
          )
        ]),
      ),
    );
  }
}
