/// PopSpell Native Flutter Game Module
///
/// Single barrel export for easy integration into the EdMaster Flutter app.
///
/// Example usage in EdMaster:
/// ```dart
/// import 'package:edmaster/pop_spell/pop_spell.dart';
///
/// Navigator.push(
///   context,
///   MaterialPageRoute(
///     builder: (_) => PopSpellGame(
///       studentId: currentStudent.id,
///       onExit: () => Navigator.pop(context),
///       onRoundComplete: (summary) {
///         debugPrint('Earned ${summary.score} pts and ${summary.starsEarned} stars');
///       },
///     ),
///   ),
/// );
/// ```
library pop_spell;

export 'data/levels_data.dart';
export 'data/word_bank.dart';
export 'engine/balloon_simulation.dart';
export 'engine/pop_spell_controller.dart';
export 'models/balloon_entity.dart';
export 'models/difficulty_level.dart';
export 'models/level_config.dart';
export 'models/player_progress.dart';
export 'models/word_item.dart';
export 'pop_spell_game.dart';
export 'screens/gameplay_screen.dart';
export 'screens/history_screen.dart';
export 'screens/title_screen.dart';
export 'services/progress_storage.dart';
export 'services/sound_engine.dart';
export 'services/wav_synth.dart';
export 'theme/pop_spell_theme.dart';
export 'widgets/balloon_canvas.dart';
export 'widgets/game_hud.dart';
export 'widgets/game_modals.dart';
export 'widgets/pop_spell_logo.dart';
export 'widgets/sky_backdrop.dart';
export 'widgets/word_tray.dart';
