import 'package:flutter/material.dart';
import 'parapop_game.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ParaPopStandaloneApp());
}

class ParaPopStandaloneApp extends StatelessWidget {
  const ParaPopStandaloneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParaPop!',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0EA5E9),
          brightness: Brightness.light,
        ),
      ),
      home: const ParaPopHomeScreen(),
    );
  }
}
