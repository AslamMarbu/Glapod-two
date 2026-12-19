import 'package:flutter/material.dart';
import '../models/parapop_models.dart';
import '../services/speech_service.dart';
import 'parapop_asset_image.dart';

class ParaPopTutorialDialog extends StatelessWidget {
  const ParaPopTutorialDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 78,
                height: 78,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFFBBF24), width: 3.5),
                ),
                child: const ParaPopAssetImage(
                  assetPath: kOwlLogoAsset,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'How to Play ParaPop!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 14),
              _stepRow(
                '1️⃣',
                'Listen & Spell',
                'The voice says the word and spells it letter by letter. Beginner keeps the word visible; Intermediate & Expert flash the word for 3 seconds!',
              ),
              _stepRow(
                '2️⃣',
                'Pop the Right Parachute',
                'Tap the matching 3D object before it splashes into the ocean to earn Gold Coins and hear a fun fact.',
              ),
              _stepRow(
                '3️⃣',
                'Win Coins & Unlock Stickers',
                'Every win adds coins to your Game and Total scores. Wrong taps and splashes cost 5 coins. Spend coins to unlock 12 trophy stickers, and each one gives you +1 coin per win.',
              ),
              _stepRow(
                '4️⃣',
                'Use Power-Ups',
                'Slow Wind slows the parachutes, Magic Hint shows the right one, and 2x Gold doubles your coins for 3 rounds. You get extra free Slows at 3 stickers and extra free Hints at 6.',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ParaPopSpeechService.instance.playClick();
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    'Got It — Let\'s Play!',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepRow(String badge, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(badge, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
