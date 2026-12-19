import 'package:flutter/material.dart';
import 'edmaster_kids_module.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EdMasterKidsStandaloneApp());
}

class EdMasterKidsStandaloneApp extends StatelessWidget {
  const EdMasterKidsStandaloneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EdMaster KIDS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0EA5E9)),
      ),
      home: const EdMasterKidsModule(
        initialChildName: 'Little Star',
      ),
    );
  }
}
