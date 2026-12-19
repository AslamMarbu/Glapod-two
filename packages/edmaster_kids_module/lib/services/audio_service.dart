import 'dart:async';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/curriculum_models.dart';

class EdMasterAudioService {
  final AudioPlayer _player = AudioPlayer(playerId: 'edmaster_voice');
  final AudioPlayer _sfxPlayer = AudioPlayer(playerId: 'edmaster_sfx');
  final FlutterTts _tts = FlutterTts();
  final Map<String, Uint8List> _bytesCache = {};
  bool voiceEnabled = true;
  int _token = 0;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await detectEdMasterAssetMode();

    // Configure native AudioCache prefix so AssetSource works in BOTH standalone & package mode!
    final prefix = edMasterAudioCachePrefix;
    _player.audioCache = AudioCache(prefix: prefix);
    _sfxPlayer.audioCache = AudioCache(prefix: prefix);

    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
    } catch (_) {}

    // CRITICAL: _sfxPlayer MUST NOT steal Android AudioFocus from _player!
    try {
      await _sfxPlayer.setPlayerMode(PlayerMode.lowLatency);
      await _sfxPlayer.setReleaseMode(ReleaseMode.stop);
      await _sfxPlayer.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
            options: {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
    } catch (_) {}

    try {
      await _tts.setLanguage('en-IN');
      await _tts.setPitch(1.32);
      await _tts.setSpeechRate(0.46);
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
  }

  Future<void> _playSfx(String sfxName) async {
    if (!voiceEnabled) return;
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.play(AssetSource('audio/$sfxName.wav'));
    } catch (_) {
      try {
        var bytes = _bytesCache['sfx_$sfxName'];
        if (bytes == null) {
          final data = await loadEdMasterAssetBytes('assets/audio/$sfxName.wav');
          bytes = data.buffer.asUint8List();
          _bytesCache['sfx_$sfxName'] = bytes;
        }
        await _sfxPlayer.play(BytesSource(bytes, mimeType: 'audio/wav'));
      } catch (_) {}
    }
  }

  void playTap() => _playSfx('sfx_tap');
  void playStrokeComplete() => _playSfx('sfx_stroke');
  void playStarReward() => _playSfx('sfx_star');
  void playFanfare() => _playSfx('sfx_fanfare');
  void playOffTrack() => _playSfx('sfx_offtrack');

  Future<void> stop() async {
    _token++;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }

  String _slug(String w) =>
      w.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// Prevent TTS engines from pronouncing standalone letter "V" as "Versus".
  String _sanitizeTtsText(String text) {
    final trimmed = text.trim();
    if (trimmed.toLowerCase() == 'v') return 'Vee';
    return trimmed
        .replaceAll(RegExp(r'\b[Vv]\s+for\b'), 'Vee for')
        .replaceAll(RegExp(r'\b(Capital|Small)\s+[Vv]\b'), r'$1 Vee');
  }

  Future<bool> _playSourceAndAwait(Source source, int myToken) async {
    if (myToken != _token) return false;
    final completer = Completer<void>();
    StreamSubscription<void>? completeSub;
    StreamSubscription<PlayerState>? stateSub;
    bool startedPlaying = false;

    void finish() {
      if (!completer.isCompleted) completer.complete();
      completeSub?.cancel();
      stateSub?.cancel();
    }

    completeSub = _player.onPlayerComplete.listen((_) => finish());
    stateSub = _player.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.playing) {
        startedPlaying = true;
      } else if (startedPlaying &&
          (state == PlayerState.completed || state == PlayerState.stopped)) {
        finish();
      }
    });

    try {
      await _player.stop();
      if (myToken != _token) {
        finish();
        return false;
      }
      await _player.play(source);
      await completer.future.timeout(
        const Duration(milliseconds: 5200),
        onTimeout: finish,
      );
      return myToken == _token;
    } catch (_) {
      finish();
      rethrow;
    }
  }

  Future<bool> _playClip(
    String clipId,
    String fallbackText, {
    int? token,
  }) async {
    if (!voiceEnabled) return false;
    if (!_initialized) await init();
    final myToken = token ?? ++_token;

    // 1. Primary path: Native AssetSource via configured AudioCache (works 100% on Android/iOS/Web!)
    try {
      final ok = await _playSourceAndAwait(
        AssetSource('audio/$clipId.mp3'),
        myToken,
      );
      return ok;
    } catch (_) {
      if (myToken != _token) return false;
    }

    // 2. Secondary path: Cached BytesSource with explicit audio/mpeg MIME type
    try {
      var bytes = _bytesCache[clipId];
      if (bytes == null) {
        final data = await loadEdMasterAssetBytes('assets/audio/$clipId.mp3');
        bytes = data.buffer.asUint8List();
        _bytesCache[clipId] = bytes;
      }
      if (myToken != _token) return false;
      final ok = await _playSourceAndAwait(
        BytesSource(bytes, mimeType: 'audio/mpeg'),
        myToken,
      );
      return ok;
    } catch (_) {
      if (myToken != _token) return false;
    }

    // 3. Offline TTS fallback (en-IN) so voice is never silent
    try {
      await _tts.speak(_sanitizeTtsText(fallbackText));
    } catch (_) {}
    return myToken == _token;
  }

  Future<void> speakLetterIntro(String letter, {bool isLower = false}) async {
    await stop();
    final l = letter.toLowerCase();
    final spoken = l == 'v' ? 'Vee' : letter;
    await _playClip(
      isLower ? 'low_$l' : 'cap_$l',
      isLower ? 'Small $spoken' : 'Capital $spoken',
    );
  }

  Future<void> speakSingleLetter(String ch) async {
    await stop();
    final lower = ch.toLowerCase();
    await _playClip(
      'let_$lower',
      lower == 'v' ? 'Vee' : ch.toUpperCase(),
    );
  }

  Future<void> speakWatchArrow() async {
    await stop();
    await _playClip('watch_arrow', 'Watch the moving arrow!');
  }

  /// Numbers speak directly ("One", "Two", "Twenty Four") — NO letter spelling!
  Future<void> speakNumber(int num, String displayWord) async {
    await stop();
    await _playClip('num_$num', displayWord);
  }

  Future<void> speakStarPraise(int stars) async {
    await stop();
    if (stars >= 5) {
      await _playClip(
        'praise_excellent',
        'Woohoo! Excellent! You are a superstar!',
      );
    } else if (stars == 4) {
      await _playClip('praise_very_good', 'Yay! Very good! Awesome job!');
    } else {
      await _playClip('praise_good_try', 'Nice! Good try! You can do it!');
    }
  }

  Future<void> speakUnlock(String? nextLetter) async {
    await stop();
    final myToken = _token;
    if (nextLetter == null) {
      await _playClip(
        'praise_all_done',
        'Amazing! You finished the entire A to Z alphabet!',
        token: myToken,
      );
      return;
    }
    final ok = await _playClip(
      'praise_unlock',
      'Hurray! Letter $nextLetter is unlocked!',
      token: myToken,
    );
    if (!ok || myToken != _token) return;
    final lower = nextLetter.toLowerCase();
    await _playClip(
      'let_$lower',
      lower == 'v' ? 'Vee' : nextLetter,
      token: myToken,
    );
  }

  Future<void> speakNumberResult(int num, String displayWord, int stars) async {
    await stop();
    final myToken = _token;
    final praiseId = stars >= 5
        ? 'praise_excellent'
        : stars == 4
            ? 'praise_very_good'
            : 'praise_good_try';
    final praiseText = stars >= 5
        ? 'Woohoo! Excellent! You are a superstar!'
        : stars == 4
            ? 'Yay! Very good! Awesome job!'
            : 'Nice! Good try! You can do it!';

    await _playClip(praiseId, praiseText, token: myToken);
    if (myToken != _token) return;
    await Future<void>.delayed(const Duration(milliseconds: 140));
    if (myToken != _token) return;
    await _playClip('num_$num', displayWord, token: myToken);
  }

  /// Returns true if spelling completed cleanly without interruption.
  Future<bool> speakWordAndSpell(
    String letter,
    String word,
    void Function(int? activeIndex) onLetterHighlight,
  ) async {
    await stop();
    final myToken = _token;
    final chars = word.toUpperCase().split('');

    // If muted, step visually through letters smoothly without audio
    if (!voiceEnabled) {
      onLetterHighlight(null);
      await Future<void>.delayed(const Duration(milliseconds: 260));
      if (myToken != _token) return false;
      for (int i = 0; i < chars.length; i++) {
        if (myToken != _token) {
          onLetterHighlight(null);
          return false;
        }
        onLetterHighlight(i);
        await Future<void>.delayed(const Duration(milliseconds: 320));
      }
      if (myToken != _token) {
        onLetterHighlight(null);
        return false;
      }
      onLetterHighlight(null);
      return true;
    }

    final l = letter.toLowerCase();
    final slug = _slug(word);
    final spokenLetter = l == 'v' ? 'Vee' : letter;

    onLetterHighlight(null);
    final okIntro = await _playClip(
      'for_${l}_$slug',
      '$spokenLetter for $word',
      token: myToken,
    );
    if (!okIntro || myToken != _token) return false;

    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (myToken != _token) return false;

    for (int i = 0; i < chars.length; i++) {
      if (myToken != _token || !voiceEnabled) {
        onLetterHighlight(null);
        return false;
      }
      onLetterHighlight(i);
      final chLower = chars[i].toLowerCase();
      if (RegExp(r'^[a-z]$').hasMatch(chLower)) {
        final okLet = await _playClip(
          'let_$chLower',
          chLower == 'v' ? 'Vee' : chars[i],
          token: myToken,
        );
        if (!okLet || myToken != _token) {
          onLetterHighlight(null);
          return false;
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 65));
    }

    if (myToken != _token || !voiceEnabled) {
      onLetterHighlight(null);
      return false;
    }
    onLetterHighlight(null);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (myToken != _token || !voiceEnabled) return false;
    return _playClip('word_$slug', word, token: myToken);
  }

  void dispose() {
    _player.dispose();
    _sfxPlayer.dispose();
    _tts.stop();
  }
}
