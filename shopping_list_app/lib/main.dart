import 'package:flutter/material.dart';
import 'package:shopping_list_app/screens/login_screen.dart';
import 'package:shopping_list_app/widgets/grocery_list.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Groceries',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 147, 229, 250),
          brightness: Brightness.dark,
          surface: const Color.fromARGB(255, 42, 51, 59),
        ),
        scaffoldBackgroundColor: const Color.fromARGB(255, 50, 58, 60),
      ),
      home: const _UserGate(),
    );
  }
}

class _UserGate extends StatefulWidget {
  const _UserGate();

  @override
  State<_UserGate> createState() => _UserGateState();
}

class _UserGateState extends State<_UserGate> {
  String? _accountId;
  String? _displayName;
  String? _password;

  bool get isAuthenticated {
    return _accountId != null && _password != null;
  }

  @override
  Widget build(BuildContext context) {
    if (!isAuthenticated) {
      return LoginScreen(
        onLogin: (accountId, username, password) {
          setState(() {
            _accountId = accountId.trim();
            _displayName = username.trim();
            _password = password;
          });
        },
      );
    }
    return GroceryList(
      accountId: _accountId!,
      initialName: _displayName ?? '',
      onLogout: () {
        setState(() {
          _accountId = null;
          _displayName = null;
          _password = null;
        });
      },
    );
  }
}
