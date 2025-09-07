import 'package:flutter/material.dart';
import 'screens/login.dart';
import 'screens/home.dart';

const String BACKEND_URL = 'http://10.0.2.2:4000';
// 👆 central place for API calls

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Reply Bubble',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: LoginScreen(),
      routes: {
        '/home': (_) => HomeScreen(),
      },
    );
  }
}
