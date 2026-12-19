import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:Edmaster/spelling_quiz.dart';
import 'package:Edmaster/word_space_game.dart';
import 'widgets.dart/appbar_page.dart';
import 'package:Edmaster/pop_spell/pop_spell.dart';
import 'package:Edmaster/storage/local_storage_service.dart';

import 'package:edmaster_kids_module/edmaster_kids_module.dart';
import 'package:parapop_game/parapop_game.dart';

class GamesZonePage extends StatefulWidget {
  const GamesZonePage({super.key});

  @override
  State<GamesZonePage> createState() => _GamesZonePageState();
}

class _GamesZonePageState extends State<GamesZonePage>
    with WidgetsBindingObserver {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isMuted = false; // 1. Added mute state tracker
  bool _isAppInForeground = true;
  bool _isGameOpen = false;

  // Updated layout mapping with rich gradients and crisp contrasting colors matching image_93451d.png
  final List<Map<String, dynamic>> games = [
    {
      "title": "First Write",
      "subtitle": "Learn ABC, Numbers and Roman Numerals",
      "image": "assets/images/edmaster_kid.png",
      "score": 0,
      "stars": 5,
      "gradient": const LinearGradient(
        colors: [Color(0xFFFF9A56), Color(0xFFFF5D8F)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      "btnIconColor": const Color(0xFFFF5D8F),
    },
    {
      "title": "PopSpell",
      "subtitle": "Pop balloons and improve your spelling",
      "image": "assets/images/popspell_game.png",
      "score": 0,
      "stars": 5,
      "gradient": const LinearGradient(
        colors: [Color(0xFF43C6E8), Color(0xFF2468C9)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      "btnIconColor": const Color(0xFF2468C9),
    },

    {
      "title": "ParaPop!",
      "subtitle": "Catch parachutes and improve your vocabulary",
      "image": "assets/images/parapop_game.png",
      "score": 0,
      "stars": 5,
      "gradient": const LinearGradient(
        colors: [Color(0xFF40C4FF), Color(0xFF536DFE)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      "btnIconColor": const Color(0xFF536DFE),
    },

    {
      "title": "SpellQuiz",
      "subtitle": "Learn correct spelling",
      "image": "assets/images/spelling_quizz.png",
      "score": 340,
      "stars": 5,
      "gradient": const LinearGradient(
        colors: [Color(0xFFB189FF), Color(0xFF7B41F5)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      "btnIconColor": const Color(0xFF7B41F5),
    },

    {
      "title": "BrainBox",
      "subtitle": "Build words and improve vocabulary",
      "image": "assets/images/wordspace.png",
      "score": 280,
      "stars": 5,
      "gradient": const LinearGradient(
        colors: [Color(0xFF6EDAA3), Color(0xFF1F9E68)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      "btnIconColor": const Color(0xFF1F9E68),
    },

    {
      "title": "Little Artist",
      "subtitle": "Fun coloring game for kids",
      "image": "assets/images/color_fill.png",
      "score": 120,
      "stars": 5,
      "gradient": const LinearGradient(
        colors: [Color(0xFFFFC64B), Color(0xFFE88905)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      "btnIconColor": const Color(0xFFE88905),
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    playBackgroundMusic();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppInForeground = state == AppLifecycleState.resumed;

    if (_isAppInForeground) {
      _resumeMusicIfAllowed();
    } else {
      _audioPlayer.pause();
    }
  }

  Future<void> _resumeMusicIfAllowed() async {
    if (!mounted || _isMuted || !_isAppInForeground || _isGameOpen) return;
    await _audioPlayer.resume();
  }

  Future<void> _openGame(Future<dynamic> Function() openGame) async {
    _isGameOpen = true;
    await _audioPlayer.pause();

    try {
      await openGame();
    } finally {
      _isGameOpen = false;
      await _resumeMusicIfAllowed();
    }
  }

  Future<void> playBackgroundMusic() async {
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);
    await _audioPlayer.play(AssetSource("music/audio.mp3"), volume: 0.4);
  }

  // 2. Added method to toggle mute state dynamically
  Future<void> _toggleMute() async {
    setState(() {
      _isMuted = !_isMuted;
    });
    // Set volume to 0.0 if muted, or restore to original 0.4 if unmuted
    await _audioPlayer.setVolume(_isMuted ? 0.0 : 0.4);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _openPopSpell() async {
    final studentData = await LocalStorageService.getStudent();

    if (!mounted) return;

    final String? studentId =
        studentData?['id']?.toString() ??
        studentData?['student_id']?.toString();

    if (studentId == null || studentId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to identify the logged-in student.'),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PopSpellGame(
          studentId: studentId,
          onExit: () {
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _showLevelSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Choose Difficulty",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              Text(
                "Select your spelling level",
                style: TextStyle(color: Colors.grey.shade600),
              ),

              const SizedBox(height: 25),

              _levelTile(
                context,
                title: "Beginner",
                subtitle: "Words with 1 - 5 letters",
                color: Colors.green,
                icon: Icons.sentiment_satisfied_alt,
                level: "beginner",
              ),

              const SizedBox(height: 15),

              _levelTile(
                context,
                title: "Intermediate",
                subtitle: "Words with 6 - 10 letters",
                color: Colors.orange,
                icon: Icons.school,
                level: "intermediate",
              ),

              const SizedBox(height: 15),

              _levelTile(
                context,
                title: "Advanced",
                subtitle: "Words with 11+ letters",
                color: Colors.red,
                icon: Icons.workspace_premium,
                level: "advanced",
              ),

              const SizedBox(height: 25),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        height: 70,
        title: "Fun Master",

        trailingWidget: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _toggleMute,
              child: Icon(
                _isMuted ? Icons.volume_off : Icons.volume_up,
                color: Colors.white,
              ),
            ),

            const SizedBox(width: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.stars, color: Colors.white, size: 18),

                  SizedBox(width: 5),

                  Text(
                    "120",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF63AAED), // Sky Blue
                  Color.fromARGB(255, 240, 255, 101), // Light Blue
                  Color.fromARGB(255, 255, 184, 90), // White
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // We use an Expanded + Center combo to keep the content mathematically in the middle of the remaining space
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: games.map((game) {
                                  return _buildGameCard(context, game);
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _fallbackControllerIcon(context, error, stackTrace) {
    return const Icon(
      Icons.sports_esports_rounded,
      size: 48,
      color: Color(0xFF1E438A),
    );
  }

  Widget _buildGameCard(BuildContext context, Map<String, dynamic> game) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        gradient: game['gradient'],
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 8,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          onTap: () {
            if (game['title'] == "First Write") {
              _openGame(
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EdMasterKidsModule(
                      initialChildName: 'Little Star',
                    ),
                  ),
                ),
              );
            } else if (game['title'] == "SpellQuiz") {
              _showLevelSelector(context);
            } else if (game['title'] == "BrainBox") {
              _openGame(
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const WordSpaceGamePage(),
                  ),
                ),
              );
            } else if (game['title'] == "PopSpell") {
              _openGame(() => _openPopSpell());
            } else if (game['title'] == "ParaPop!") {
              _openGame(
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ParaPopHomeScreen()),
                ),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Character Illustration Vector Space
                Container(
                  width: 95,
                  height: 95,
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage(game['image']),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Card details panel
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        game['title'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        game['subtitle'],
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 13,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Score layout with mini stars alignment
                      Row(
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            color: Color(0xFFFFF066),
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${game['score']}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Row(
                            children: List.generate(
                              game['stars'],
                              (index) => const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFF066),
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Pure white circular action button matching the layout
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: game['btnIconColor'],
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _levelTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
    required String level,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.pop(context);

        _openGame(
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => QuizGamePage(level: level)),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(.1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color,
              child: Icon(icon, color: Colors.white),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(subtitle),
                ],
              ),
            ),

            Icon(Icons.arrow_forward_ios, color: color),
          ],
        ),
      ),
    );
  }
}
