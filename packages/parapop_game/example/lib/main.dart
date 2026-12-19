import 'package:flutter/material.dart';
import 'package:parapop_game/parapop_game.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HostAppExample());
}

class HostAppExample extends StatelessWidget {
  const HostAppExample({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Host App + ParaPop!',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0EA5E9),
      ),
      home: const _HostLauncherScreen(),
    );
  }
}

class _HostLauncherScreen extends StatefulWidget {
  const _HostLauncherScreen();

  @override
  State<_HostLauncherScreen> createState() => _HostLauncherScreenState();
}

class _HostLauncherScreenState extends State<_HostLauncherScreen> {
  int _latestCoins = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Flutter App')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Latest ParaPop Coins: $_latestCoins 🪙',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Open ParaPop! Game'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (ctx) => ParaPopHomeScreen(
                      onExit: () => Navigator.of(ctx).pop(),
                      onCoinsChanged: (total) {
                        if (mounted) setState(() => _latestCoins = total);
                      },
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
