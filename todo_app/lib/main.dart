import 'package:flutter/material.dart';
import 'package:flutter_internals/keys/keys.dart';

void main() {
  // final numbers = [1, 2, 3];
  // numbers.add(4);
  // const numbers2 = [1, 2, 3];
  // numbers2.add(4);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Flutter Internals'),
        ),
        body: const Keys(),
      ),
    );
  }
}
