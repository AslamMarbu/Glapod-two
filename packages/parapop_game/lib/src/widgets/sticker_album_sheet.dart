import 'package:flutter/material.dart';
import '../data/word_bank.dart';
import '../models/parapop_models.dart';
import '../services/speech_service.dart';

class StickerAlbumSheet extends StatelessWidget {
  final int totalCoins;
  final List<String> unlockedIds;
  final String? equippedId;
  final ValueChanged<TrophySticker> onUnlock;
  final ValueChanged<String> onEquip;

  const StickerAlbumSheet({
    super.key,
    required this.totalCoins,
    required this.unlockedIds,
    required this.equippedId,
    required this.onUnlock,
    required this.onEquip,
  });

  @override
  Widget build(BuildContext context) {
    final unlockedCount = unlockedIds.length;
    final freeHintBonus = unlockedCount >= 3 ? 1 : 0;
    final freeSlowBonus = unlockedCount >= 6 ? 1 : 0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.84,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
            child: Row(
              children: [
                const Text('🏆', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Trophy Stickers Collection',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'Every unlocked sticker gives +1 bonus coin on every pop!',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    ParaPopSpeechService.instance.playClick();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Active Perks: +${unlockedCount}🪙/win · +${freeHintBonus} Hint · +${freeSlowBonus} Slow',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '🪙 $totalCoins',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.90,
              ),
              itemCount: kTrophyStickers.length,
              itemBuilder: (context, index) {
                final sticker = kTrophyStickers[index];
                final isUnlocked = unlockedIds.contains(sticker.id);
                final isEquipped = equippedId == sticker.id;
                final canAfford = totalCoins >= sticker.cost;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isUnlocked
                          ? [sticker.colorA, sticker.colorB]
                          : [const Color(0xFFF1F5F9), const Color(0xFFE2E8F0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isEquipped
                          ? const Color(0xFF059669)
                          : isUnlocked
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFFCBD5E1),
                      width: isEquipped ? 3 : 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Opacity(
                        opacity: isUnlocked ? 1.0 : 0.45,
                        child: Text(sticker.emoji, style: const TextStyle(fontSize: 44)),
                      ),
                      Column(
                        children: [
                          Text(
                            sticker.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            sticker.tagline,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isUnlocked
                              ? () {
                                  ParaPopSpeechService.instance.playClick();
                                  onEquip(sticker.id);
                                }
                              : canAfford
                                  ? () {
                                      ParaPopSpeechService.instance.playFanfare();
                                      onUnlock(sticker);
                                    }
                                  : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isEquipped
                                ? const Color(0xFF059669)
                                : isUnlocked
                                    ? const Color(0xFF0EA5E9)
                                    : const Color(0xFFF59E0B),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            isEquipped
                                ? 'Equipped ✓'
                                : isUnlocked
                                    ? 'Equip Buddy'
                                    : 'Unlock 🪙 ${sticker.cost}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
