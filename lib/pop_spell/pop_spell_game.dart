import 'dart:async';
import 'package:flutter/material.dart';
import 'engine/pop_spell_controller.dart';
import 'models/difficulty_level.dart';
import 'models/player_progress.dart';
import 'screens/gameplay_screen.dart';
import 'screens/history_screen.dart';
import 'screens/title_screen.dart';
import 'theme/pop_spell_theme.dart';

/// Main native Flutter widget for PopSpell.
///
/// Drop this directly into any route or screen of the EdMaster app:
/// ```dart
/// Navigator.push(
///   context,
///   MaterialPageRoute(
///     builder: (_) => PopSpellGame(
///       studentId: currentStudent.id,
///       onExit: () => Navigator.pop(context),
///       onRoundComplete: (summary) {
///         // Optional: update EdMaster rewards / leaderboard
///       },
///     ),
///   ),
/// );
/// ```
class PopSpellGame extends StatefulWidget {
  /// Optional unique student identifier to isolate saved progress per learner.
  final String? studentId;

  /// Starting difficulty selected on the Title screen.
  final DifficultyLevel initialLevel;

  /// Optional HTTPS endpoint for server-side Gemini Indian English TTS
  /// (e.g. 'https://your-server.example.com/api/tts').
  /// When omitted or offline, native on-device Indian English TTS (`en-IN`) is used automatically.
  final String? ttsEndpoint;

  /// Optional base URL for syncing progress snapshots (`POST /api/profiles`).
  final String? backendApiBaseUrl;

  /// Optional callback invoked when the learner taps the Back button on the Title screen.
  final VoidCallback? onExit;

  /// Optional callback fired whenever a 5-word round completes.
  final void Function(RoundSummaryData summary)? onRoundComplete;

  /// Optional callback fired whenever saved progress updates.
  final void Function(PlayerProgress progress)? onProgressChange;

  /// Set to `true` when embedding inside an existing Scaffold or container;
  /// when `false` (default), renders its own full-screen Scaffold & SafeArea.
  final bool embedded;

  const PopSpellGame({
    super.key,
    this.studentId,
    this.initialLevel = DifficultyLevel.beginner,
    this.ttsEndpoint,
    this.backendApiBaseUrl,
    this.onExit,
    this.onRoundComplete,
    this.onProgressChange,
    this.embedded = false,
  });

  @override
  State<PopSpellGame> createState() => _PopSpellGameState();
}

class _PopSpellGameState extends State<PopSpellGame>
    with WidgetsBindingObserver {
  late final PopSpellController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = PopSpellController(
      initialLevel: widget.initialLevel,
      studentId: widget.studentId,
      ttsEndpoint: widget.ttsEndpoint,
      backendApiBaseUrl: widget.backendApiBaseUrl,
      onRoundComplete: widget.onRoundComplete,
      onProgressChange: widget.onProgressChange,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Auto-pause active gameplay if learner backgrounds the app
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_controller.phase == GamePhase.playing) {
        _controller.pauseGame();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  bool _handleSystemBack() {
    switch (_controller.phase) {
      case GamePhase.playing:
        _controller.pauseGame();
        return false;
      case GamePhase.paused:
        _controller.resumeGame();
        return false;
      case GamePhase.history:
      case GamePhase.roundSummary:
      case GamePhase.gameOver:
        _controller.backToTitleMenu();
        return false;
      case GamePhase.titleMenu:
        if (widget.onExit != null) {
          widget.onExit!();
          return false;
        }
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget gameBody = ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final Widget screen;
        switch (_controller.phase) {
          case GamePhase.titleMenu:
            screen = TitleScreen(
              selectedLevel: _controller.selectedLevel,
              onSelectLevel: _controller.selectLevel,
              onStartGame: (lvl, {bool resetCycleFirst = false}) {
                unawaited(
                  _controller.startRound(
                    lvl,
                    resetCycleFirst: resetCycleFirst,
                  ),
                );
              },
              onResetAllProgress: () {
                unawaited(_controller.resetAllProgress());
              },
              onOpenHistory: _controller.openHistory,
              onExit: widget.onExit,
              progress: _controller.progress,
              muted: _controller.muted,
              onToggleMute: _controller.toggleMute,
              soundEngine: _controller.soundEngine,
            );
            break;
          case GamePhase.history:
            screen = HistoryScreen(
              profileMeta: _controller.profileMeta,
              progress: _controller.progress,
              onBack: _controller.backToTitleMenu,
            );
            break;
          case GamePhase.playing:
          case GamePhase.paused:
          case GamePhase.roundSummary:
          case GamePhase.gameOver:
            screen = GameplayScreen(controller: _controller);
            break;
        }

        return PopScope(
          canPop: _controller.phase == GamePhase.titleMenu &&
              widget.onExit == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _handleSystemBack();
            }
          },
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  PopSpellTheme.sky300,
                  PopSpellTheme.sky100,
                  PopSpellTheme.emerald100,
                ],
              ),
            ),
            child: screen,
          ),
        );
      },
    );

    if (widget.embedded) {
      return gameBody;
    }

    return Scaffold(
      backgroundColor: PopSpellTheme.sky200,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWideDesktop = constraints.maxWidth >= 600;
            if (!isWideDesktop) {
              return gameBody;
            }
            // Centered mobile-proportioned card on tablets/desktops
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                    maxHeight: 850,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.85),
                        width: 4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2E0F172A),
                          blurRadius: 28,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: gameBody,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
