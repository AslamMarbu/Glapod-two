import 'package:flutter/material.dart';
import '../data/levels_data.dart';
import '../models/player_progress.dart';
import '../theme/pop_spell_theme.dart';

/// Points & Stars History screen matching PopSpell's clean History view
/// (points and stars breakdown only, with no student form or admin buttons).
class HistoryScreen extends StatelessWidget {
  final StudentProfileMeta profileMeta;
  final PlayerProgress progress;
  final VoidCallback onBack;

  const HistoryScreen({
    super.key,
    required this.profileMeta,
    required this.progress,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final int cumulativePoints = progress.cumulativePoints;
    final int bestLevelPoints = progress.bestLevelPoints;
    final int bestStarRating = progress.bestStarRating;
    final int totalStarRating = profileMeta.totalStarRating;
    final int lastStarRating = profileMeta.lastStarRating;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PopSpellTheme.sky100,
            PopSpellTheme.sky50,
            PopSpellTheme.emerald50,
          ],
        ),
      ),
      child: Column(
        children: [
          // Top Bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              border: const Border(
                bottom: BorderSide(color: PopSpellTheme.sky100),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Material(
                  color: PopSpellTheme.slate100,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onBack,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.arrow_back_rounded,
                            size: 18,
                            color: PopSpellTheme.slate800,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Back',
                            style: PopSpellTheme.body(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: PopSpellTheme.slate800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Text(
                  'History',
                  style: PopSpellTheme.display(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: PopSpellTheme.slate900,
                  ),
                ),
                const SizedBox(width: 68),
              ],
            ),
          ),

          // Scrollable Stats & Level Breakdown
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2x2 Summary Cards
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            borderColor: PopSpellTheme.amber200,
                            icon: Icons.emoji_events_rounded,
                            iconColor: PopSpellTheme.amber500,
                            label: 'Cumulative Points',
                            labelColor: PopSpellTheme.amber700,
                            value: PopSpellTheme.formatNumber(cumulativePoints),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(
                            borderColor: PopSpellTheme.emerald200,
                            icon: Icons.workspace_premium_rounded,
                            iconColor: PopSpellTheme.emerald500,
                            label: 'Best Level Points',
                            labelColor: PopSpellTheme.emerald700,
                            value: PopSpellTheme.formatNumber(bestLevelPoints),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            borderColor: PopSpellTheme.sky200,
                            icon: Icons.star_rounded,
                            iconColor: PopSpellTheme.amber400,
                            label: 'Total Star Rating',
                            labelColor: PopSpellTheme.sky700,
                            value: '$totalStarRating ★',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: PopSpellTheme.violet200),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0D0F172A),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Best / Last Stars',
                                  style: PopSpellTheme.body(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: PopSpellTheme.violet700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      '$bestStarRating/5',
                                      style: PopSpellTheme.monoNum(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: PopSpellTheme.slate900,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Last: $lastStarRating/5',
                                      style: PopSpellTheme.body(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: PopSpellTheme.slate500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Per-Level Breakdown Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: PopSpellTheme.sky100),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0D0F172A),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Level Points & Stars History',
                            style: PopSpellTheme.display(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: PopSpellTheme.slate800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...kLevelOrder.map((lvl) {
                            final cfg = kLevelConfigs[lvl]!;
                            final lp = progress.forLevel(lvl);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: PopSpellTheme.slate50,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: PopSpellTheme.slate200),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: cfg.accentColor,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              cfg.title,
                                              style: PopSpellTheme.display(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: PopSpellTheme.slate900,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        RichText(
                                          text: TextSpan(
                                            style: PopSpellTheme.body(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: PopSpellTheme.slate500,
                                            ),
                                            children: [
                                              const TextSpan(text: 'Points: '),
                                              TextSpan(
                                                text: '${lp.totalPoints}',
                                                style: PopSpellTheme.monoNum(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: PopSpellTheme.slate800,
                                                ),
                                              ),
                                              const TextSpan(
                                                text: ' · Best Round: ',
                                              ),
                                              TextSpan(
                                                text: '${lp.bestScore}',
                                                style: PopSpellTheme.monoNum(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: PopSpellTheme.slate800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Best: ${lp.bestStars}/5 ★',
                                        style: PopSpellTheme.body(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: PopSpellTheme.amber600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Last: ${lp.lastStars}/5 ★',
                                        style: PopSpellTheme.body(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: PopSpellTheme.slate500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final Color borderColor;
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color labelColor;
  final String value;

  const _StatCard({
    required this.borderColor,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.labelColor,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: PopSpellTheme.body(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: labelColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: PopSpellTheme.monoNum(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: PopSpellTheme.slate900,
            ),
          ),
        ],
      ),
    );
  }
}
