import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import '../models/parapop_models.dart';
import 'edge_tts_client.dart';

class _CachedVoiceClip {
  final Uint8List bytes;
  final List<List<int>>? timings;

  const _CachedVoiceClip({required this.bytes, this.timings});
}

class _PrefetchJob {
  final String key;
  final String text;
  final String mode;

  const _PrefetchJob({required this.key, required this.text, required this.mode});
}

/// Complete Indian-English Arjun Neural Voice + Offline Fallback + Multi-Channel WAV SFX engine.
/// 1:1 parity with ParaPop! Web:
/// - Plays the EXACT same Arjun Indian-English Neural Voice via /api/tts with exact millisecond
///   X-Speech-Timings word boundaries so letter tiles pop up 100% IN PARALLEL with Arjun's voice!
/// - Caches audio + timings in RAM (LRU 220) for 0ms instant replay even on 4+ rapid taps.
/// - Sequential priority prefetcher yields immediately to active speech so gameplay stays fast.
/// - Automatically trims trailing silence after the last letter so parachutes drop snappily.
/// - Seamlessly falls back to offline device en-IN male flutter_tts when offline.
/// - Dedicated 3-player SFX pool prevents pop/coin/fanfare from ever clipping each other or voice.
class ParaPopSpeechService {
  static final ParaPopSpeechService instance = ParaPopSpeechService._();
  ParaPopSpeechService._();

  /// Optional custom HTTP TTS proxy URL. When empty (default), connects DIRECTLY to
  /// Microsoft Edge Neural TTS (en-IN-PrabhatNeural / Arjun) with zero backend needed!
  String ttsBaseUrl = '';
  bool useNeuralVoice = true;

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _voicePlayer = AudioPlayer();
  final List<AudioPlayer> _sfxPool = List.generate(3, (_) => AudioPlayer());
  int _sfxCursor = 0;

  final Map<String, Uint8List> _sfxCache = {};
  final LinkedHashMap<String, _CachedVoiceClip> _voiceCache = LinkedHashMap();
  final Map<String, Future<_CachedVoiceClip?>> _inFlightFetches = {};
  final List<_PrefetchJob> _prefetchQueue = [];
  bool _prefetchWorkerRunning = false;
  int _highPriorityInFlight = 0;

  bool _initialized = false;
  bool soundEnabled = true;
  int _speechSessionId = 0;
  final Set<VoidCallback> _activeFinishers = {};
  Timer? _syncTimer;

  void Function(String text, int start, int end, String word)? _activeTtsProgress;
  VoidCallback? _activeTtsDone;

  static const int _maxVoiceCacheEntries = 220;

  static const Map<String, String> _compoundMap = {
    'ashgourd': 'ash gourd',
    'atv': 'A, T, V',
    'bamboogrove': 'bamboo grove',
    'bittergourd': 'bitter gourd',
    'blackbean': 'black bean',
    'bloodorange': 'blood orange',
    'bottlegourd': 'bottle gourd',
    'bowtie': 'bow tie',
    'bulletrain': 'bullet train',
    'cablecar': 'cable car',
    'curryleaf': 'curry leaf',
    'custardapple': 'custard apple',
    'dragonfruit': 'dragon fruit',
    'dumptruck': 'dump truck',
    'firetruck': 'fire truck',
    'gokart': 'go kart',
    'greenapple': 'green apple',
    'greenbean': 'green bean',
    'hotdog': 'hot dog',
    'icecream': 'ice cream',
    'icecreamvan': 'ice cream van',
    'ivygourd': 'ivy gourd',
    'kidneybean': 'kidney bean',
    'limabean': 'lima bean',
    'lotusroot': 'lotus root',
    'mailtruck': 'mail truck',
    'passionfruit': 'passion fruit',
    'policevan': 'police van',
    'quadbike': 'quad bike',
    'racecar': 'race car',
    'redapple': 'red apple',
    'redcabbage': 'red cabbage',
    'redpepper': 'red pepper',
    'ridgegourd': 'ridge gourd',
    'schoolbus': 'school bus',
    'snakegourd': 'snake gourd',
    'starfruit': 'star fruit',
    'steamtrain': 'steam train',
    'sweetcorn': 'sweet corn',
    'sweetpotato': 'sweet potato',
    'tailorbird': 'tailor bird',
    'tankertruck': 'tanker truck',
    'towtruck': 'tow truck',
    'woodapple': 'wood apple',
    'yellowcorn': 'yellow corn',
    'yoyo': 'yo-yo',
  };

  static const Map<String, String> _nonRhoticMap = {
    'morning': 'mawning',
    'mornings': 'mawnings',
    'warm': 'wawm',
    'warmth': 'wawmth',
    'corn': 'cawn',
    'popcorn': 'popcawn',
    'acorn': 'aycawn',
    'unicorn': 'unicawn',
    'horn': 'hawn',
    'hornbill': 'hawnbill',
    'thorn': 'thawn',
    'fork': 'fawk',
    'forklift': 'fawklift',
    'horse': 'haws',
    'seahorse': 'seahaws',
    'storm': 'stawm',
    'short': 'shawt',
    'sport': 'spawt',
    'stork': 'stawk',
    'torch': 'tawch',
    'north': 'nawth',
    'tortoise': 'tawtus',
    'tornado': 'tawnaydo',
    'scorpion': 'scawpion',
    'door': 'daw',
    'floor': 'flaw',
    'board': 'bawd',
    'skateboard': 'skatebawd',
    'keyboard': 'keybawd',
    'cupboard': 'cubbud',
    'uniform': 'unifawm',
    'salmon': 'samon',
    'almond': 'ahmond',
    'sword': 'sawd',
  };

  bool get isSpeechActive => _activeFinishers.isNotEmpty;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _voicePlayer.setReleaseMode(ReleaseMode.stop);
      await _voicePlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
        ),
      );
      final sfxContext = AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.ambient,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      );
      for (final p in _sfxPool) {
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setAudioContext(sfxContext);
      }
    } catch (_) {}
    try {
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(false);
      await _tts.setLanguage('en-IN');
      await _selectPreferredIndianMaleVoice();
      _tts.setCompletionHandler(() {
        final cb = _activeTtsDone;
        _activeTtsDone = null;
        _activeTtsProgress = null;
        cb?.call();
      });
      _tts.setErrorHandler((_) {
        final cb = _activeTtsDone;
        _activeTtsDone = null;
        _activeTtsProgress = null;
        cb?.call();
      });
      _tts.setCancelHandler(() {
        final cb = _activeTtsDone;
        _activeTtsDone = null;
        _activeTtsProgress = null;
        cb?.call();
      });
      _tts.setProgressHandler((String text, int start, int end, String word) {
        _activeTtsProgress?.call(text, start, end, word);
      });
    } catch (_) {
      // Fallback safely if platform TTS setup throws
    }
    unawaited(_preloadSfx());
  }

  Future<void> _preloadSfx() async {
    for (final name in const ['pop', 'coin', 'error', 'splash', 'fanfare']) {
      await _loadSfxBytes(name);
    }
  }

  Future<Uint8List?> _loadSfxBytes(String name) async {
    if (_sfxCache.containsKey(name)) return _sfxCache[name];
    final candidates = [
      'packages/$kParaPopPackageName/assets/audio/$name.wav',
      'assets/audio/$name.wav',
    ];
    for (final key in candidates) {
      try {
        final data = await rootBundle.load(key);
        final bytes = data.buffer.asUint8List();
        _sfxCache[name] = bytes;
        return bytes;
      } catch (_) {}
    }
    return null;
  }

  Future<void> _playSfx(String name, {double volume = 0.78}) async {
    if (!soundEnabled) return;
    await init();
    try {
      final bytes = await _loadSfxBytes(name);
      if (bytes == null) return;
      final player = _sfxPool[_sfxCursor % _sfxPool.length];
      _sfxCursor = (_sfxCursor + 1) % _sfxPool.length;
      await player.stop();
      await player.setVolume(volume);
      await player.play(BytesSource(bytes));
    } catch (_) {}
  }

  Future<void> _selectPreferredIndianMaleVoice() async {
    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is! List) return;
      Map<String, String>? preferred;
      for (final v in rawVoices) {
        if (v is! Map) continue;
        final name = (v['name'] ?? '').toString().toLowerCase();
        final locale = (v['locale'] ?? '').toString().toLowerCase();
        if (!locale.contains('en-in') && !locale.contains('en_in')) continue;
        if (name.contains('female') || name.contains('neerja') || name.contains('heera') || name.contains('veena')) {
          continue;
        }
        if (name.contains('rishi') ||
            name.contains('prabhat') ||
            name.contains('end') ||
            name.contains('ene') ||
            name.contains('male')) {
          preferred = {
            'name': v['name'].toString(),
            'locale': v['locale'].toString(),
          };
          break;
        }
        preferred ??= {
          'name': v['name'].toString(),
          'locale': v['locale'].toString(),
        };
      }
      if (preferred != null) {
        await _tts.setVoice(preferred);
      }
    } catch (_) {}
  }

  String _polishPronunciation(String text) {
    var result = text;
    for (final entry in _compoundMap.entries) {
      result = result.replaceAll(
        RegExp('\\b${entry.key}\\b', caseSensitive: false),
        entry.value,
      );
    }
    result = result.replaceAllMapped(
      RegExp(r'\b(Sun|Mon|Tue|Wed|Thu|Fri|Sat|Fig|Cap|Sub)\.'),
      (m) => '${m.group(1)!.toLowerCase()}!',
    );
    for (final entry in _nonRhoticMap.entries) {
      result = result.replaceAll(
        RegExp('\\b${entry.key}\\b', caseSensitive: false),
        entry.value,
      );
    }
    return result;
  }

  String _formatSpellingPrompt(String word, bool spellLetters) {
    final cleanWord = word.trim();
    if (!spellLetters) {
      return '${cleanWord.toLowerCase()}!';
    }
    final letters = cleanWord.toUpperCase().split('').join(', ');
    return '${cleanWord.toLowerCase()}! $letters.';
  }

  String _formatCelebrationAndFact(String praise, String word, String fact) {
    final parts = <String>[];
    final p = praise.trim();
    final w = word.trim();
    if (p.isNotEmpty && w.isNotEmpty) {
      parts.add('$p ${w.toLowerCase()}!');
    } else if (p.isNotEmpty) {
      parts.add(p);
    } else if (w.isNotEmpty) {
      parts.add('${w.toLowerCase()}!');
    }
    if (fact.trim().isNotEmpty) {
      parts.add(fact.trim());
    }
    return parts.join(' ');
  }

  String formatWrongTapMessage(String wrongWord) =>
      'Oops! That is ${wrongWord.trim().toLowerCase()}. Try again!';

  String _makeCacheKey(String text, String mode) => 'v12|arjun|$mode|$text';

  void _putVoiceCache(String key, _CachedVoiceClip clip) {
    _voiceCache.remove(key);
    while (_voiceCache.length >= _maxVoiceCacheEntries) {
      _voiceCache.remove(_voiceCache.keys.first);
    }
    _voiceCache[key] = clip;
  }

  String _formatEdgeSsmlText(String rawText, String mode) {
    if (mode == 'spell') {
      final match = RegExp(r'^([^.!?]+)[.!?:]\s*([A-Z](?:,\s*[A-Z])+)\.?$').firstMatch(rawText.trim());
      if (match != null) {
        final spokenWord = _polishPronunciation(match.group(1)!.trim().toLowerCase());
        final letters = match
            .group(2)!
            .split(',')
            .map((ch) {
              final clean = ch.trim().toUpperCase();
              return clean == 'Z' ? 'Zed' : clean;
            })
            .where((s) => s.isNotEmpty)
            .toList();
        return '$spokenWord: ${letters.join(", ")}.';
      }
    }
    if (mode == 'word') {
      final cleanWord = rawText.replaceAll(RegExp(r'[.!?:]+$'), '').trim().toLowerCase();
      return '${_polishPronunciation(cleanWord)}!';
    }
    return _polishPronunciation(rawText);
  }

  Future<_CachedVoiceClip?> _fetchNeuralClip(
    String text,
    String mode, {
    required bool highPriority,
  }) async {
    if (!useNeuralVoice) return null;
    final key = _makeCacheKey(text, mode);
    final cached = _voiceCache[key];
    if (cached != null) return cached;

    final existing = _inFlightFetches[key];
    if (existing != null) return existing;

    final future = () async {
      if (highPriority) _highPriorityInFlight += 1;
      try {
        final attempts = highPriority ? 2 : 1;
        final rate = mode == 'spell'
            ? '-4%'
            : mode == 'fact'
                ? '+2%'
                : '-2%';
        final ssmlText = _formatEdgeSsmlText(text, mode);

        for (int attempt = 0; attempt < attempts; attempt++) {
          if (attempt > 0) {
            await Future<void>.delayed(const Duration(milliseconds: 120));
          }

          // 1. Optional custom HTTP TTS proxy (only if explicitly configured by host app)
          if (ttsBaseUrl.trim().isNotEmpty) {
            try {
              final uri = Uri.parse('${ttsBaseUrl.replaceAll(RegExp(r"/+$"), "")}/api/tts');
              final resp = await http
                  .post(
                    uri,
                    headers: const {'Content-Type': 'application/json'},
                    body: jsonEncode({'text': text, 'voiceId': 'arjun', 'mode': mode}),
                  )
                  .timeout(Duration(milliseconds: highPriority ? 3600 : 4500));
              final ct = (resp.headers['content-type'] ?? '').toLowerCase();
              if (resp.statusCode == 200 && ct.contains('audio') && resp.bodyBytes.length > 64) {
                List<List<int>>? timings;
                final header = resp.headers['x-speech-timings'];
                if (header != null && header.isNotEmpty) {
                  try {
                    final decoded = jsonDecode(header);
                    if (decoded is List) {
                      timings = [
                        for (final item in decoded)
                          if (item is List && item.length >= 2)
                            [(item[0] as num).round(), (item[1] as num).round()],
                      ];
                    }
                  } catch (_) {}
                }
                final clip = _CachedVoiceClip(bytes: resp.bodyBytes, timings: timings);
                _putVoiceCache(key, clip);
                return clip;
              }
            } catch (_) {}
          }

          // 2. Direct standalone Microsoft Edge Neural TTS (exact Arjun en-IN-PrabhatNeural + WordBoundary!)
          try {
            final res = await EdgeTtsClient.synthesize(
              ssmlText,
              pitch: '+6Hz',
              rate: rate,
              wordBoundaries: mode == 'spell',
              timeout: Duration(milliseconds: highPriority ? 5200 : 6500),
            );
            if (res != null && res.audioBytes.length > 64) {
              final clip = _CachedVoiceClip(
                bytes: res.audioBytes,
                timings: res.wordBoundaries.isNotEmpty ? res.wordBoundaries : null,
              );
              _putVoiceCache(key, clip);
              return clip;
            }
          } catch (_) {}
        }
        return null;
      } finally {
        if (highPriority) {
          _highPriorityInFlight = (_highPriorityInFlight - 1).clamp(0, 999);
        }
        _inFlightFetches.remove(key);
      }
    }();

    _inFlightFetches[key] = future;
    return future;
  }

  void clearPrefetchQueue() {
    _prefetchQueue.clear();
  }

  static const int _maxPrefetchQueue = 16;

  /// Queues a background fetch. `urgent` jobs go to the FRONT of the queue, so
  /// the next round's audio is fetched before anything else.
  void _enqueuePrefetch(String text, String mode, {bool urgent = false}) {
    if (!soundEnabled || !useNeuralVoice || text.trim().isEmpty) return;
    final key = _makeCacheKey(text, mode);
    if (_voiceCache.containsKey(key) || _inFlightFetches.containsKey(key)) return;

    final existing = _prefetchQueue.indexWhere((j) => j.key == key);
    if (existing >= 0) {
      if (urgent && existing > 0) {
        final job = _prefetchQueue.removeAt(existing);
        _prefetchQueue.insert(0, job);
      }
    } else if (urgent) {
      _prefetchQueue.insert(0, _PrefetchJob(key: key, text: text, mode: mode));
    } else if (_prefetchQueue.length < _maxPrefetchQueue) {
      _prefetchQueue.add(_PrefetchJob(key: key, text: text, mode: mode));
    }

    if (!_prefetchWorkerRunning) {
      unawaited(_drainPrefetchQueue());
    }
  }

  Future<void> _drainPrefetchQueue() async {
    if (_prefetchWorkerRunning) return;
    _prefetchWorkerRunning = true;
    try {
      while (_prefetchQueue.isNotEmpty) {
        if (!soundEnabled || !useNeuralVoice) {
          _prefetchQueue.clear();
          break;
        }
        if (_highPriorityInFlight > 0) {
          await Future<void>.delayed(const Duration(milliseconds: 120));
          continue;
        }
        final job = _prefetchQueue.removeAt(0);
        if (_voiceCache.containsKey(job.key)) continue;
        await _fetchNeuralClip(job.text, job.mode, highPriority: false);
      }
    } finally {
      _prefetchWorkerRunning = false;
    }
  }

  void prefetchWordSpelling(String word, {bool urgent = false}) =>
      _enqueuePrefetch(_formatSpellingPrompt(word, true), 'spell', urgent: urgent);

  void prefetchWordOnly(String word, {bool urgent = false}) =>
      _enqueuePrefetch(_formatSpellingPrompt(word, false), 'word', urgent: urgent);

  void prefetchCelebrationAndFact(String praise, String word, String fact) {
    final msg = _formatCelebrationAndFact(praise, word, fact);
    if (msg.isNotEmpty) _enqueuePrefetch(msg, 'fact');
  }

  void prefetchWrongTapMessage(String wrongWord) =>
      _enqueuePrefetch(formatWrongTapMessage(wrongWord), 'feedback');

  /// Immediately stops active voice & resolves all superseded Futures (safe for rapid 4+ taps!)
  Future<void> stop() async {
    _speechSessionId += 1;
    _syncTimer?.cancel();
    _syncTimer = null;
    _activeTtsProgress = null;
    _activeTtsDone = null;
    try {
      await _voicePlayer.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
    final pending = List<VoidCallback>.from(_activeFinishers);
    _activeFinishers.clear();
    for (final fn in pending) {
      try {
        fn();
      } catch (_) {}
    }
  }

  Future<bool> _playNeuralClip(
    _CachedVoiceClip clip,
    int session, {
    int letterCount = 0,
    void Function(int? idx)? onLetterIndex,
  }) async {
    if (session != _speechSessionId) return false;
    final completer = Completer<bool>();
    StreamSubscription<void>? completeSub;
    Timer? guardTimer;
    Timer? trimTimer;
    bool settled = false;
    late final VoidCallback cancelFn;

    void finish(bool ok) {
      if (settled) return;
      settled = true;
      _activeFinishers.remove(cancelFn);
      completeSub?.cancel();
      guardTimer?.cancel();
      trimTimer?.cancel();
      if (session == _speechSessionId) {
        _syncTimer?.cancel();
        _syncTimer = null;
        onLetterIndex?.call(null);
      }
      if (!completer.isCompleted) {
        completer.complete(ok);
      }
    }

    cancelFn = () => finish(false);
    _activeFinishers.add(cancelFn);

    completeSub = _voicePlayer.onPlayerComplete.listen((_) {
      finish(session == _speechSessionId);
    });

    List<({double start, double end})>? windows;
    double? trimEndSec;
    if (letterCount > 0 && clip.timings != null && clip.timings!.length >= letterCount) {
      final slice = clip.timings!.sublist(clip.timings!.length - letterCount);
      const leadIn = 0.03;
      windows = List.generate(letterCount, (i) {
        final s = (slice[i][0] / 1000.0 - leadIn).clamp(0.0, 999.0);
        final e = slice[i][1] / 1000.0;
        final nextS = i + 1 < letterCount
            ? ((slice[i + 1][0] / 1000.0 - leadIn).clamp(s + 0.08, 999.0))
            : e + 0.22;
        final endClamped = (e + 0.22 < nextS ? e + 0.22 : nextS);
        return (start: s, end: endClamped < e + 0.04 ? e + 0.04 : endClamped);
      });
      trimEndSec = slice.last[1] / 1000.0 + 0.26;
    }

    try {
      await _voicePlayer.stop();
      if (session != _speechSessionId) {
        finish(false);
        return false;
      }
      await _voicePlayer.setVolume(1.0);
      await _voicePlayer.play(BytesSource(clip.bytes));
      if (session != _speechSessionId) {
        finish(false);
        return false;
      }

      final watch = Stopwatch()..start();
      if (letterCount > 0 && onLetterIndex != null) {
        int? lastSent;
        _syncTimer?.cancel();
        _syncTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
          if (settled || session != _speechSessionId) {
            timer.cancel();
            return;
          }
          final elapsed = watch.elapsedMicroseconds / 1e6;
          int? active;
          if (windows != null) {
            for (int i = 0; i < windows.length; i++) {
              if (elapsed >= windows[i].start && elapsed < windows[i].end) {
                active = i;
                break;
              }
            }
          } else {
            // Smooth fallback pacing if server timings absent
            final wordSpan = 0.45 + letterCount * 0.03;
            if (elapsed >= wordSpan) {
              final idx = ((elapsed - wordSpan) / 0.42).floor();
              if (idx >= 0 && idx < letterCount) active = idx;
            }
          }
          if (active != lastSent) {
            lastSent = active;
            onLetterIndex(active);
          }
        });
      }

      if (trimEndSec != null) {
        trimTimer = Timer(Duration(milliseconds: (trimEndSec * 1000).ceil()), () {
          if (session == _speechSessionId) {
            unawaited(_voicePlayer.stop());
          }
          finish(session == _speechSessionId);
        });
      }

      guardTimer = Timer(const Duration(milliseconds: 9500), () {
        finish(session == _speechSessionId);
      });

      return await completer.future;
    } catch (_) {
      finish(false);
      return false;
    }
  }

  Future<bool> _speakOfflineFallback(
    String text,
    int session, {
    required double pitch,
    required double rate,
    int letterCount = 0,
    void Function(int? idx)? onLetterIndex,
  }) async {
    if (session != _speechSessionId || !soundEnabled) return false;
    final completer = Completer<bool>();
    bool settled = false;
    Timer? guardTimer;
    Timer? fallbackLetterTimer;
    bool gotNativeProgress = false;
    late final VoidCallback cancelFn;

    void finish(bool ok) {
      if (settled) return;
      settled = true;
      _activeFinishers.remove(cancelFn);
      guardTimer?.cancel();
      fallbackLetterTimer?.cancel();
      if (session == _speechSessionId) {
        _activeTtsProgress = null;
        _activeTtsDone = null;
        onLetterIndex?.call(null);
      }
      if (!completer.isCompleted) completer.complete(ok);
    }

    cancelFn = () => finish(false);
    _activeFinishers.add(cancelFn);

    _activeTtsDone = () => finish(session == _speechSessionId);
    if (letterCount > 0 && onLetterIndex != null) {
      int letterCursor = -1;
      final colonPos = text.indexOf(':');
      _activeTtsProgress = (String full, int start, int end, String word) {
        if (settled || session != _speechSessionId) return;
        if (colonPos >= 0 && start > colonPos) {
          gotNativeProgress = true;
          fallbackLetterTimer?.cancel();
          letterCursor += 1;
          if (letterCursor < letterCount) {
            onLetterIndex(letterCursor);
          }
        }
      };

      // Parallel timer backup for Android TTS engines that don't emit progress callbacks
      final watch = Stopwatch()..start();
      int? lastTickIdx;
      final wordLeadSec = 0.56 + (letterCount * 0.025).clamp(0.0, 0.25);
      fallbackLetterTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
        if (settled || session != _speechSessionId || gotNativeProgress) {
          timer.cancel();
          return;
        }
        final elapsed = watch.elapsedMilliseconds / 1000.0;
        if (elapsed >= wordLeadSec) {
          final idx = ((elapsed - wordLeadSec) / 0.44).floor();
          if (idx >= 0 && idx < letterCount && idx != lastTickIdx) {
            lastTickIdx = idx;
            onLetterIndex(idx);
          } else if (idx >= letterCount) {
            timer.cancel();
          }
        }
      });
    }

    guardTimer = Timer(Duration(milliseconds: letterCount > 0 ? 6000 : 8000), () {
      finish(session == _speechSessionId);
    });

    try {
      await _tts.stop();
      if (session != _speechSessionId) {
        finish(false);
        return false;
      }
      await _tts.setPitch(pitch);
      await _tts.setSpeechRate(rate);
      if (session != _speechSessionId) {
        finish(false);
        return false;
      }
      await _tts.speak(text);
      return await completer.future;
    } catch (_) {
      finish(false);
      return false;
    }
  }

  Future<bool> speakWordThenSpelling(
    String word, {
    bool spellLetters = true,
    void Function(int? idx)? onLetterIndex,
    void Function(bool speaking)? onSpeakingChange,
  }) async {
    await init();
    await stop();
    final session = _speechSessionId;

    if (!soundEnabled) {
      onSpeakingChange?.call(true);
      onLetterIndex?.call(null);
      await Future<void>.delayed(const Duration(milliseconds: 850));
      if (session == _speechSessionId) {
        onSpeakingChange?.call(false);
      }
      return session == _speechSessionId;
    }

    onSpeakingChange?.call(true);
    onLetterIndex?.call(null);

    final prompt = _formatSpellingPrompt(word, spellLetters);
    final clip = await _fetchNeuralClip(prompt, spellLetters ? 'spell' : 'word', highPriority: true);
    // Crucial: if a newer tap superseded us, exit quietly WITHOUT clearing newer tap's speaking state!
    if (session != _speechSessionId) return false;

    bool ok = false;
    if (clip != null) {
      ok = await _playNeuralClip(
        clip,
        session,
        letterCount: spellLetters ? word.length : 0,
        onLetterIndex: onLetterIndex,
      );
    }

    if (!ok && session == _speechSessionId) {
      final spokenWord = _polishPronunciation(word.toLowerCase());
      final offlineText = spellLetters
          ? '$spokenWord: ${word.toUpperCase().replaceAll(RegExp(r"[^A-Z]"), "").split("").map((ch) => ch == "Z" ? "Zed" : ch).join(", ")}.'
          : '$spokenWord!';
      ok = await _speakOfflineFallback(
        offlineText,
        session,
        pitch: spellLetters ? 1.08 : 1.12,
        rate: spellLetters ? 0.41 : 0.47,
        letterCount: spellLetters ? word.length : 0,
        onLetterIndex: onLetterIndex,
      );
    }

    if (session != _speechSessionId) return false;
    onLetterIndex?.call(null);
    onSpeakingChange?.call(false);
    return ok;
  }

  Future<bool> speakCelebrationAndFact(
    String praise,
    String word,
    String fact, {
    void Function(bool speaking)? onSpeakingChange,
  }) async {
    await init();
    await stop();
    final session = _speechSessionId;
    if (!soundEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      return session == _speechSessionId;
    }

    onSpeakingChange?.call(true);
    final fullMsg = _formatCelebrationAndFact(praise, word, fact);
    final clip = await _fetchNeuralClip(fullMsg, 'fact', highPriority: true);
    if (session != _speechSessionId) return false;

    bool ok = false;
    if (clip != null) {
      ok = await _playNeuralClip(clip, session);
    }
    if (!ok && session == _speechSessionId) {
      ok = await _speakOfflineFallback(
        _polishPronunciation(fullMsg),
        session,
        pitch: 1.14,
        rate: 0.46,
      );
    }
    if (session == _speechSessionId) {
      onSpeakingChange?.call(false);
    }
    return ok && session == _speechSessionId;
  }

  void speakWrongTap(String wrongWord) {
    if (!soundEnabled) return;
    unawaited(() async {
      await init();
      await stop();
      final session = _speechSessionId;
      final msg = formatWrongTapMessage(wrongWord);
      final clip = await _fetchNeuralClip(msg, 'feedback', highPriority: true);
      if (session != _speechSessionId) return;
      if (clip != null) {
        final played = await _playNeuralClip(clip, session);
        if (played) return;
      }
      if (session == _speechSessionId) {
        await _speakOfflineFallback(_polishPronunciation(msg), session, pitch: 1.12, rate: 0.50);
      }
    }());
  }

  Future<bool> speakSplashMessage(String targetWord) async {
    await init();
    await stop();
    final session = _speechSessionId;
    if (!soundEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      return session == _speechSessionId;
    }
    final msg = 'Oh no! Splash! That was ${targetWord.toLowerCase()}. Let\'s try the next one!';
    final clip = await _fetchNeuralClip(msg, 'feedback', highPriority: true);
    if (session != _speechSessionId) return false;
    if (clip != null) {
      final played = await _playNeuralClip(clip, session);
      if (played) return true;
    }
    if (session != _speechSessionId) return false;
    return _speakOfflineFallback(_polishPronunciation(msg), session, pitch: 1.10, rate: 0.48);
  }

  Future<void> speakWordAndSpelling(String word) => speakWordThenSpelling(word, spellLetters: true);
  Future<void> speakWordOnly(String word) => speakWordThenSpelling(word, spellLetters: false);
  Future<void> speakFunFact(String fact) => speakCelebrationAndFact('', '', fact);
  Future<void> speakFeedback(String message) => speakCelebrationAndFact('', '', message);

  void playClick() {
    if (!soundEnabled) return;
    HapticFeedback.selectionClick();
    SystemSound.play(SystemSoundType.click);
  }

  void playPopAndCoin() {
    if (!soundEnabled) return;
    HapticFeedback.mediumImpact();
    unawaited(_playSfx('pop', volume: 0.85));
    Future<void>.delayed(const Duration(milliseconds: 140), () {
      unawaited(_playSfx('coin', volume: 0.72));
    });
  }

  void playErrorBoing() {
    if (!soundEnabled) return;
    HapticFeedback.heavyImpact();
    unawaited(_playSfx('error', volume: 0.80));
  }

  void playSplash() {
    if (!soundEnabled) return;
    HapticFeedback.heavyImpact();
    unawaited(_playSfx('splash', volume: 0.85));
  }

  void playFanfare() {
    if (!soundEnabled) return;
    HapticFeedback.mediumImpact();
    unawaited(_playSfx('fanfare', volume: 0.85));
  }
}
