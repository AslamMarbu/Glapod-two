import 'package:flutter/material.dart';

/// Package name used for resolving bundled assets when imported via pubspec.yaml.
const String kParaPopPackageName = 'parapop_game';

enum ParaPopLevel { beginner, intermediate, expert }

class LevelConfig {
  final ParaPopLevel id;
  final String title;
  final String subtitle;
  final int totalRounds;
  final double dropDurationSec;
  final int? wordDisplaySeconds;
  final int baseCoins;
  final int wrongPenalty;
  final Color accentColor;
  final Color lightBg;
  final String skyAsset;
  final String ruleSummary;

  const LevelConfig({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.totalRounds,
    required this.dropDurationSec,
    required this.wordDisplaySeconds,
    required this.baseCoins,
    required this.wrongPenalty,
    required this.accentColor,
    required this.lightBg,
    required this.skyAsset,
    required this.ruleSummary,
  });
}

const Map<ParaPopLevel, LevelConfig> kLevelConfigs = {
  ParaPopLevel.beginner: LevelConfig(
    id: ParaPopLevel.beginner,
    title: 'Beginner',
    subtitle: 'See, Listen & Pop',
    totalRounds: 100,
    dropDurationSec: 16.5,
    wordDisplaySeconds: null,
    baseCoins: 10,
    wrongPenalty: 5,
    accentColor: Color(0xFF059669),
    lightBg: Color(0xFFECFDF5),
    skyAsset: 'assets/images/sky_sunny_bay.jpg',
    ruleSummary: 'Gentle parachutes · Word stays visible · Voice says word & spells',
  ),
  ParaPopLevel.intermediate: LevelConfig(
    id: ParaPopLevel.intermediate,
    title: 'Intermediate',
    subtitle: '3-Second Flash & Pop',
    totalRounds: 100,
    dropDurationSec: 7.6,
    wordDisplaySeconds: 3,
    baseCoins: 15,
    wrongPenalty: 5,
    accentColor: Color(0xFFD97706),
    lightBg: Color(0xFFFFFBEB),
    skyAsset: 'assets/images/sky_sunset_cove.jpg',
    ruleSummary: 'Fast parachutes · Word shows for 3 seconds · Voice says word & spells',
  ),
  ParaPopLevel.expert: LevelConfig(
    id: ParaPopLevel.expert,
    title: 'Expert',
    subtitle: '3-Second Flash & Super-Fast',
    totalRounds: 100,
    dropDurationSec: 5.4,
    wordDisplaySeconds: 3,
    baseCoins: 20,
    wrongPenalty: 5,
    accentColor: Color(0xFFE11D48),
    lightBg: Color(0xFFFFF1F2),
    skyAsset: 'assets/images/sky_starry_lagoon.jpg',
    ruleSummary: 'Super-fast parachutes · Word shows for 3 seconds · Voice says word & spells',
  ),
};

class WordItem {
  final String id;
  final String word;
  final String emoji;
  final String? imageAsset;
  final String category;
  final String visualGroup;
  final String fact;

  const WordItem({
    required this.id,
    required this.word,
    required this.emoji,
    this.imageAsset,
    required this.category,
    required this.visualGroup,
    required this.fact,
  });
}

class TrophySticker {
  final String id;
  final String name;
  final String emoji;
  final int cost;
  final String tagline;
  final Color colorA;
  final Color colorB;

  const TrophySticker({
    required this.id,
    required this.name,
    required this.emoji,
    required this.cost,
    required this.tagline,
    required this.colorA,
    required this.colorB,
  });
}

class ParachutePalette {
  final Color stripeA;
  final Color stripeB;
  final Color stripeC;
  final Color rim;
  final Color ringBorder;

  const ParachutePalette({
    required this.stripeA,
    required this.stripeB,
    required this.stripeC,
    required this.rim,
    required this.ringBorder,
  });
}

const List<ParachutePalette> kParachutePalettes = [
  ParachutePalette(
    stripeA: Color(0xFFFF595E),
    stripeB: Color(0xFFFFCA3A),
    stripeC: Color(0xFFFFFFFF),
    rim: Color(0xFFD9383D),
    ringBorder: Color(0xFFFF595E),
  ),
  ParachutePalette(
    stripeA: Color(0xFF06B6D4),
    stripeB: Color(0xFF34D399),
    stripeC: Color(0xFFFEF9C3),
    rim: Color(0xFF0891B2),
    ringBorder: Color(0xFF06B6D4),
  ),
  ParachutePalette(
    stripeA: Color(0xFFEC4899),
    stripeB: Color(0xFFA855F7),
    stripeC: Color(0xFFFFF1F2),
    rim: Color(0xFFBE185D),
    ringBorder: Color(0xFFEC4899),
  ),
  ParachutePalette(
    stripeA: Color(0xFFF97316),
    stripeB: Color(0xFFFACC15),
    stripeC: Color(0xFFFFFBEB),
    rim: Color(0xFFC2410C),
    ringBorder: Color(0xFFF97316),
  ),
  ParachutePalette(
    stripeA: Color(0xFF3B82F6),
    stripeB: Color(0xFF38BDF8),
    stripeC: Color(0xFFFFFFFF),
    rim: Color(0xFF1D4ED8),
    ringBorder: Color(0xFF3B82F6),
  ),
  ParachutePalette(
    stripeA: Color(0xFF22C55E),
    stripeB: Color(0xFFFDE047),
    stripeC: Color(0xFFF0FDF4),
    rim: Color(0xFF15803D),
    ringBorder: Color(0xFF22C55E),
  ),
];

const List<String> kPraiseMessages = [
  'Congratulations!',
  'Super Star!',
  'Awesome Pop!',
  'Brilliant Job!',
  'Way To Go!',
  'Fantastic!',
  'Amazing Catch!',
];

const Map<String, String> kCategoryEmojis = {
  'All': '🌈',
  'Animals': '🦁',
  'Birds': '🦜',
  'Vehicles': '🚀',
  'Fruits': '🍎',
  'Vegetables': '🥕',
  'Food': '🍕',
  'Nature': '🌻',
  'Home': '⏰',
  'Toys & Sports': '⚽',
  'Clothes & Body': '👑',
};

const String kOwlLogoAsset = 'assets/images/edmaster_owl.png';
const String kSunnySkyAsset = 'assets/images/sky_sunny_bay.jpg';
