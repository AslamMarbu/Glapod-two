import 'package:flutter/material.dart';
import '../data/word_bank.dart';
import '../models/parapop_models.dart';
import '../services/speech_service.dart';
import '../services/storage_service.dart';
import '../widgets/parapop_asset_image.dart';
import '../widgets/sticker_album_sheet.dart';
import '../widgets/tutorial_dialog.dart';
import 'parapop_game_screen.dart';

class ParaPopHomeScreen extends StatefulWidget {
  /// Optional callback when embedded inside a parent Flutter app (renders a Back button).
  final VoidCallback? onExit;

  /// Optional callback fired whenever the player's Total Coins balance changes.
  final ValueChanged<int>? onCoinsChanged;

  /// Optional callback fired whenever the player masters a new vocabulary word.
  final ValueChanged<String>? onWordMastered;

  /// Optional initial category ('All' or one of kAllCategories).
  final String initialCategory;

  /// Optional initial difficulty level.
  final ParaPopLevel initialLevel;

  const ParaPopHomeScreen({
    super.key,
    this.onExit,
    this.onCoinsChanged,
    this.onWordMastered,
    this.initialCategory = 'All',
    this.initialLevel = ParaPopLevel.beginner,
  });

  @override
  State<ParaPopHomeScreen> createState() => _ParaPopHomeScreenState();
}

class _ParaPopHomeScreenState extends State<ParaPopHomeScreen> {
  final _storage = ParaPopStorageService();
  PlayerProgress _progress = const PlayerProgress();
  late String _selectedCategory;
  late ParaPopLevel _selectedLevel;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _selectedLevel = widget.initialLevel;
    ParaPopSpeechService.instance.init();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final p = await _storage.load();
    ParaPopSpeechService.instance.soundEnabled = p.soundEnabled;
    if (!mounted) return;
    setState(() {
      _progress = p;
      _loaded = true;
    });
    widget.onCoinsChanged?.call(p.totalCoins);
    if (!p.tutorialSeen && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openTutorial();
      });
    }
  }

  Future<void> _updateProgress(PlayerProgress next) async {
    final prevCoins = _progress.totalCoins;
    setState(() => _progress = next);
    await _storage.save(next);
    if (next.totalCoins != prevCoins) {
      widget.onCoinsChanged?.call(next.totalCoins);
    }
  }

  void _openTutorial() {
    showDialog<void>(
      context: context,
      builder: (_) => const ParaPopTutorialDialog(),
    ).then((_) {
      if (!_progress.tutorialSeen) {
        _updateProgress(_progress.copyWith(tutorialSeen: true));
      }
    });
  }

  void _openStickers() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => StickerAlbumSheet(
          totalCoins: _progress.totalCoins,
          unlockedIds: _progress.unlockedStickers,
          equippedId: _progress.equippedStickerId,
          onUnlock: (sticker) {
            if (_progress.totalCoins < sticker.cost ||
                _progress.unlockedStickers.contains(sticker.id)) {
              return;
            }
            final next = _progress.copyWith(
              totalCoins: _progress.totalCoins - sticker.cost,
              unlockedStickers: [..._progress.unlockedStickers, sticker.id],
              equippedStickerId: sticker.id,
            );
            _updateProgress(next);
            setModalState(() {});
          },
          onEquip: (id) {
            _updateProgress(_progress.copyWith(equippedStickerId: id));
            setModalState(() {});
          },
        ),
      ),
    );
  }

  Future<void> _toggleSound() async {
    final next = !_progress.soundEnabled;
    ParaPopSpeechService.instance.soundEnabled = next;
    if (!next) {
      await ParaPopSpeechService.instance.stop();
    } else {
      ParaPopSpeechService.instance.playClick();
    }
    await _updateProgress(_progress.copyWith(soundEnabled: next));
  }

  Future<void> _startGame({ParaPopLevel? overrideLevel}) async {
    ParaPopSpeechService.instance.playClick();
    final chosenLevel = overrideLevel ?? _selectedLevel;
    final nextLevel = await Navigator.of(context).push<ParaPopLevel?>(
      MaterialPageRoute(
        builder: (_) => ParaPopGameScreen(
          level: chosenLevel,
          category: _selectedCategory,
          initialProgress: _progress,
          onProgressUpdated: _updateProgress,
          onWordMastered: widget.onWordMastered,
        ),
      ),
    );
    await _loadProgress();
    if (nextLevel != null && mounted) {
      setState(() => _selectedLevel = nextLevel);
      _startGame(overrideLevel: nextLevel);
    }
  }

  TrophySticker? get _equippedSticker {
    if (_progress.equippedStickerId == null) return null;
    for (final s in kTrophyStickers) {
      if (s.id == _progress.equippedStickerId) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selectedCfg = kLevelConfigs[_selectedLevel]!;
    final categories = ['All', ...kAllCategories];
    final savedRound = _progress.roundIndexByLevel[_selectedLevel] ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0284C7),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: SizedBox.expand(
              child: ParaPopAssetImage(
                assetPath: kSunnySkyAsset,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF0284C7).withAlpha(115),
                  Colors.transparent,
                  const Color(0xFF0369A1).withAlpha(95),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      if (widget.onExit != null) ...[
                        InkWell(
                          onTap: () {
                            ParaPopSpeechService.instance.playClick();
                            widget.onExit!();
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(50),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      const Text(
                        'ParaPop!',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          shadows: [
                            Shadow(color: Color(0xFF0369A1), offset: Offset(0, 2), blurRadius: 4),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Stickers Button
                      InkWell(
                        onTap: () {
                          ParaPopSpeechService.instance.playClick();
                          _openStickers();
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(48),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withAlpha(130)),
                          ),
                          child: Row(
                            children: [
                              Text(_equippedSticker?.emoji ?? '🏆', style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 4),
                              Text(
                                '${_progress.unlockedStickers.length}/${kTrophyStickers.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Sound Toggle
                      InkWell(
                        onTap: _toggleSound,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(48),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withAlpha(130)),
                          ),
                          child: Icon(
                            _progress.soundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Total Coins Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFDE047), Color(0xFFF59E0B)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: const Color(0xFFB45309), width: 2),
                        ),
                        child: Row(
                          children: [
                            const Text('🪙', style: TextStyle(fontSize: 17)),
                            const SizedBox(width: 4),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'TOTAL',
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF78350F),
                                  ),
                                ),
                                Text(
                                  '${_progress.totalCoins}',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF451A03),
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Center Card
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(246),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0369A1).withAlpha(90),
                                blurRadius: 30,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Mascot Header
                              Row(
                                children: [
                                  Container(
                                    width: 66,
                                    height: 66,
                                    padding: const EdgeInsets.all(6),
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
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Pop the Right Parachute!',
                                          style: TextStyle(
                                            fontSize: 21,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF0F172A),
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _loaded && _progress.masteredWords.isNotEmpty
                                              ? 'Listen, spell & pop · ${_progress.masteredWords.length} words learned'
                                              : 'Listen, spell, and pop before the splash!',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: _openTutorial,
                                    tooltip: 'How to Play',
                                    icon: const Icon(Icons.help_outline_rounded, color: Color(0xFF0284C7)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Category Dropdown
                              const Text(
                                '1. Choose Object Category',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F9FF),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFBAE6FD), width: 2),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: categories.contains(_selectedCategory)
                                        ? _selectedCategory
                                        : 'All',
                                    isExpanded: true,
                                    borderRadius: BorderRadius.circular(16),
                                    items: categories
                                        .map(
                                          (cat) => DropdownMenuItem(
                                            value: cat,
                                            child: Text(
                                              cat == 'All'
                                                  ? '🌈  All Categories (1,000 Words)'
                                                  : '${kCategoryEmojis[cat] ?? "✨"}  $cat (100 Words)',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) {
                                      if (val == null) return;
                                      ParaPopSpeechService.instance.playClick();
                                      setState(() => _selectedCategory = val);
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Level Selector
                              const Text(
                                '2. Choose Difficulty Level',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: ParaPopLevel.values.map((lvl) {
                                  final cfg = kLevelConfigs[lvl]!;
                                  final selected = _selectedLevel == lvl;
                                  final lvlRound = _progress.roundIndexByLevel[lvl] ?? 0;
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 3),
                                      child: GestureDetector(
                                        onTap: () {
                                          ParaPopSpeechService.instance.playClick();
                                          setState(() => _selectedLevel = lvl);
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 160),
                                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                                          decoration: BoxDecoration(
                                            color: selected ? cfg.accentColor : cfg.lightBg,
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(
                                              color: cfg.accentColor,
                                              width: selected ? 2.5 : 1.5,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              Text(
                                                cfg.title,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w900,
                                                  color: selected ? Colors.white : cfg.accentColor,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '+${cfg.baseCoins}🪙 · #${lvlRound + 1}',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: selected
                                                      ? Colors.white.withAlpha(235)
                                                      : const Color(0xFF475569),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                selectedCfg.ruleSummary,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Play Now CTA
                              ElevatedButton.icon(
                                onPressed: () => _startGame(),
                                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                                label: Text(
                                  savedRound > 0 && savedRound < 100
                                      ? 'Continue ${selectedCfg.title} (Round ${savedRound + 1})'
                                      : 'Play ${selectedCfg.title} Now',
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: selectedCfg.accentColor,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
