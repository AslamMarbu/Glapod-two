import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'wav_synth.dart';

enum HapticType { pop, wrong, word, miss }

/// Native Flutter sound effects, Indian English (en-IN) word pronunciation,
/// optional server Gemini TTS support, and tactile haptic feedback engine.
class PopSpellSoundEngine {
  PopSpellSoundEngine({String? ttsEndpoint})
      : _ttsEndpoint = (ttsEndpoint ?? '').trim() {
    _synth.warmUp();
    _initTts();
  }

  final PopSpellWavSynth _synth = PopSpellWavSynth();
  final FlutterTts _tts = FlutterTts();

  // Pool of lightweight SFX players so rapid balloon pops never clip each other
  final List<AudioPlayer> _sfxPool = List.generate(4, (_) => AudioPlayer());
  int _sfxCursor = 0;
  final AudioPlayer _voicePlayer = AudioPlayer();

  bool _muted = false;
  bool _ttsInitialized = false;
  String _ttsEndpoint;
  int _speakRequestSeq = 0;
  DateTime? _ttsServerCooldownUntil;

  final Map<String, Uint8List> _ttsAudioCache = {};

  bool get isMuted => _muted;

  void setTtsEndpoint(String? endpoint) {
    _ttsEndpoint = (endpoint ?? '').trim();
  }

  Future<void> _initTts() async {
    if (_ttsInitialized) return;
    _ttsInitialized = true;
    try {
      await _tts.setLanguage('en-IN');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.18);
      await _tts.setVolume(1.0);
      await _selectPreferredIndianEnglishVoice();
    } catch (_) {
      // Device TTS may be unavailable in headless tests
    }
  }

  Future<void> _selectPreferredIndianEnglishVoice() async {
    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is! List) return;

      final voices = rawVoices
          .whereType<Map>()
          .map((m) => Map<String, String>.fromEntries(
                m.entries.map(
                  (e) => MapEntry(e.key.toString(), e.value?.toString() ?? ''),
                ),
              ))
          .toList();

      final enInVoices = voices.where((v) {
        final loc = (v['locale'] ?? '').toLowerCase();
        return loc == 'en-in' ||
            loc.startsWith('en_in') ||
            loc.startsWith('en-in');
      }).toList();

      if (enInVoices.isNotEmpty) {
        final brightRegex = RegExp(
          r'veena|neerja|heera|kanya|tara|ananya|isha|sara|kavya|ena|ene|enc|female|woman|girl',
          caseSensitive: false,
        );
        final maleRegex = RegExp(
          r'rishi|prabhat|ravi|end|male|man',
          caseSensitive: false,
        );
        final naturalRegex = RegExp(
          r'india|google|natural|neural',
          caseSensitive: false,
        );

        Map<String, String>? chosen;
        for (final v in enInVoices) {
          if (brightRegex.hasMatch(v['name'] ?? '')) {
            chosen = v;
            break;
          }
        }
        chosen ??= enInVoices.cast<Map<String, String>?>().firstWhere(
              (v) => v != null && !maleRegex.hasMatch(v['name'] ?? ''),
              orElse: () => null,
            );
        chosen ??= enInVoices.cast<Map<String, String>?>().firstWhere(
              (v) => v != null && naturalRegex.hasMatch(v['name'] ?? ''),
              orElse: () => null,
            );
        chosen ??= enInVoices.first;

        await _tts.setVoice({
          'name': chosen['name'] ?? '',
          'locale': chosen['locale'] ?? 'en-IN',
        });
      }
    } catch (_) {
      // Fall back to default en-IN locale
    }
  }

  void setMuted(bool muted) {
    _muted = muted;
    if (muted) {
      unawaited(_voicePlayer.stop());
      unawaited(_tts.stop());
    }
  }

  Future<void> _playSfxBytes(Uint8List wavBytes) async {
    if (_muted) return;
    try {
      final player = _sfxPool[_sfxCursor];
      _sfxCursor = (_sfxCursor + 1) % _sfxPool.length;
      await player.stop();
      await player.setVolume(1.0);
      await player.play(BytesSource(wavBytes));
    } catch (_) {
      // Ignore audio focus/platform exceptions
    }
  }

  void playPopAndChime(int stepIndex) {
    unawaited(_playSfxBytes(_synth.popAndChime(stepIndex)));
  }

  void playWrongTap() {
    unawaited(_playSfxBytes(_synth.wrongTap()));
  }

  void playWordComplete() {
    unawaited(_playSfxBytes(_synth.wordComplete()));
  }

  void playMissLife() {
    unawaited(_playSfxBytes(_synth.missLife()));
  }

  void playRoundVictory() {
    unawaited(_playSfxBytes(_synth.roundVictory()));
  }

  void playTestSound([String? currentWord]) {
    _muted = false;
    playPopAndChime(2);
    if (currentWord != null && currentWord.isNotEmpty) {
      Future<void>.delayed(const Duration(milliseconds: 180), () {
        if (!_muted) {
          speakWord(currentWord);
        }
      });
    }
  }

  Future<Uint8List?> _fetchServerTts(String word) async {
    if (_ttsEndpoint.isEmpty) return null;
    if (_ttsServerCooldownUntil != null &&
        DateTime.now().isBefore(_ttsServerCooldownUntil!)) {
      return null;
    }

    final key = word.trim().toUpperCase();
    if (key.isEmpty) return null;

    final cached = _ttsAudioCache[key];
    if (cached != null) return cached;

    try {
      final res = await http
          .post(
            Uri.parse(_ttsEndpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'word': key}),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 429 || res.statusCode == 503) {
        _ttsServerCooldownUntil =
            DateTime.now().add(const Duration(minutes: 10));
        return null;
      }
      if (res.statusCode < 200 || res.statusCode >= 300) return null;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final b64 = decoded['audioBase64'] as String?;
      if (b64 == null || b64.isEmpty) return null;

      final bytes = base64Decode(b64);
      if (_ttsAudioCache.length >= 200) {
        _ttsAudioCache.remove(_ttsAudioCache.keys.first);
      }
      _ttsAudioCache[key] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// Speaks the target word in clear Indian English (uses optional server TTS
  /// when configured, otherwise falls back instantly to native device en-IN TTS).
  void speakWord(String word) {
    if (_muted) return;
    final clean = word.trim();
    if (clean.isEmpty) return;

    final requestId = ++_speakRequestSeq;
    unawaited(_speakInternal(clean, requestId));
  }

  Future<void> _speakInternal(String word, int requestId) async {
    try {
      await _voicePlayer.stop();
      await _tts.stop();
    } catch (_) {}

    if (_muted || requestId != _speakRequestSeq) return;

    final serverBytes = await _fetchServerTts(word);
    if (_muted || requestId != _speakRequestSeq) return;

    if (serverBytes != null) {
      try {
        await _voicePlayer.setVolume(1.0);
        await _voicePlayer.play(BytesSource(serverBytes));
        return;
      } catch (_) {
        // Fall through to native device TTS
      }
    }

    // Brief 65ms gap after stop() prevents Android from clipping the first syllable
    await Future<void>.delayed(const Duration(milliseconds: 65));
    if (_muted || requestId != _speakRequestSeq) return;

    try {
      await _initTts();
      await _tts.setSpeechRate(0.45);
      await _tts.speak(word.toLowerCase());
    } catch (_) {
      // Speech synthesis unavailable
    }
  }

  /// Speaks a single popped letter immediately in clear Indian English.
  void speakLetter(String letter) {
    if (_muted) return;
    final clean = letter.trim().toUpperCase();
    if (clean.isEmpty) return;

    final requestId = ++_speakRequestSeq;
    unawaited(_speakLetterInternal(clean[0], requestId));
  }

  Future<void> _speakLetterInternal(String letter, int requestId) async {
    try {
      await _voicePlayer.stop();
      await _tts.stop();
    } catch (_) {}

    if (_muted || requestId != _speakRequestSeq) return;

    // Brief gap after stop() prevents Android from clipping the letter
    await Future<void>.delayed(const Duration(milliseconds: 25));
    if (_muted || requestId != _speakRequestSeq) return;

    try {
      await _initTts();
      await _tts.setSpeechRate(0.52);
      await _tts.speak(letter);
    } catch (_) {
      // Speech synthesis unavailable
    }
  }

  void triggerHaptic(HapticType type) {
    try {
      switch (type) {
        case HapticType.pop:
          HapticFeedback.lightImpact();
          break;
        case HapticType.wrong:
          HapticFeedback.selectionClick();
          break;
        case HapticType.word:
          HapticFeedback.mediumImpact();
          break;
        case HapticType.miss:
          HapticFeedback.heavyImpact();
          break;
      }
    } catch (_) {
      // Ignore on unsupported platforms
    }
  }

  Future<void> dispose() async {
    await _tts.stop();
    await _voicePlayer.dispose();
    for (final p in _sfxPool) {
      await p.dispose();
    }
  }
}
