import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart procedural PCM WAV synthesizer mirroring every Web Audio API
/// sound effect in the original PopSpell game — zero external audio assets needed.
class PopSpellWavSynth {
  static const int _sampleRate = 22050;
  static const List<double> _pentatonicHz = [
    523.25,
    587.33,
    659.25,
    783.99,
    880.00,
    1046.50,
    1174.66,
    1318.51,
    1567.98,
  ];

  final List<Uint8List?> _popCache = List<Uint8List?>.filled(9, null);
  Uint8List? _wrongTapCache;
  Uint8List? _wordCompleteCache;
  Uint8List? _missLifeCache;
  Uint8List? _roundVictoryCache;

  /// Pre-warm all tiny sound buffers in memory for instant zero-lag playback.
  void warmUp() {
    for (int i = 0; i < _pentatonicHz.length; i++) {
      popAndChime(i);
    }
    wrongTap();
    wordComplete();
    missLife();
    roundVictory();
  }

  /// Crisp balloon snap pop + rubber thump + ascending pentatonic bell chime.
  Uint8List popAndChime(int stepIndex) {
    final idx = stepIndex.abs() % _pentatonicHz.length;
    final cached = _popCache[idx];
    if (cached != null) return cached;

    const double durationSec = 0.31;
    final int totalSamples = (_sampleRate * durationSec).round();
    final Float64List mix = Float64List(totalSamples);
    final math.Random rng = math.Random(101 + idx * 37);

    // 1. Balloon snap pop (45ms decaying filtered noise burst)
    final int noiseSamples = (_sampleRate * 0.045).round();
    double prevRaw = 0;
    double prevLp = 0;
    for (int i = 0; i < noiseSamples && i < totalSamples; i++) {
      final double t = i / _sampleRate;
      final double env = math.exp(-i / (noiseSamples * 0.28));
      final double raw = (rng.nextDouble() * 2.0 - 1.0) * env;
      // Simple bandpass-like difference + smoothing
      final double hp = raw - 0.65 * prevRaw;
      prevRaw = raw;
      prevLp = prevLp + 0.35 * (hp - prevLp);
      final double gain = 0.36 * math.pow(0.003, t / 0.045);
      mix[i] += prevLp * gain;
    }

    // 2. Rubber thump sine drop (300 Hz -> 75 Hz over 65ms)
    final int thumpSamples = (_sampleRate * 0.068).round();
    double thumpPhase = 0;
    for (int i = 0; i < thumpSamples && i < totalSamples; i++) {
      final double frac = (i / (_sampleRate * 0.065)).clamp(0.0, 1.0);
      final double freq = 300.0 * math.pow(75.0 / 300.0, frac);
      thumpPhase += 2.0 * math.pi * freq / _sampleRate;
      final double gain = 0.26 * math.pow(0.004, frac);
      mix[i] += math.sin(thumpPhase) * gain;
    }

    // 3. Ascending cheerful pentatonic triangle bell chime
    final double chimeFreq = _pentatonicHz[idx];
    final int chimeStart = (_sampleRate * 0.010).round();
    final int chimeEnd = (_sampleRate * 0.295).round();
    double chimePhase = 0;
    for (int i = chimeStart; i < chimeEnd && i < totalSamples; i++) {
      final double t = (i - chimeStart) / _sampleRate;
      chimePhase += 2.0 * math.pi * chimeFreq / _sampleRate;
      final double env = t < 0.015
          ? (t / 0.015) * 0.25
          : 0.25 * math.pow(0.004, ((t - 0.015) / 0.265).clamp(0.0, 1.0));
      mix[i] += _triangleWave(chimePhase) * env;
    }

    final wav = _encodeWav(mix);
    _popCache[idx] = wav;
    return wav;
  }

  /// Gentle playful wobble when tapping a distractor or out-of-order balloon.
  Uint8List wrongTap() {
    if (_wrongTapCache != null) return _wrongTapCache!;
    const double durationSec = 0.14;
    final int totalSamples = (_sampleRate * durationSec).round();
    final Float64List mix = Float64List(totalSamples);
    double phase = 0;
    for (int i = 0; i < totalSamples; i++) {
      final double frac = (i / (_sampleRate * 0.12)).clamp(0.0, 1.0);
      final double freq = 220.0 * math.pow(140.0 / 220.0, frac);
      phase += 2.0 * math.pi * freq / _sampleRate;
      final double gain = 0.20 * math.pow(0.005, (i / totalSamples));
      mix[i] = _triangleWave(phase) * gain;
    }
    _wrongTapCache = _encodeWav(mix);
    return _wrongTapCache!;
  }

  /// Joyful 4-note chord arpeggio when a word is completed.
  Uint8List wordComplete() {
    if (_wordCompleteCache != null) return _wordCompleteCache!;
    const notes = [523.25, 659.25, 783.99, 1046.50];
    const double durationSec = 0.62;
    final int totalSamples = (_sampleRate * durationSec).round();
    final Float64List mix = Float64List(totalSamples);

    for (int n = 0; n < notes.length; n++) {
      final double freq = notes[n];
      final int startIdx = (_sampleRate * (n * 0.065)).round();
      final int noteLen = (_sampleRate * 0.36).round();
      double phase = 0;
      for (int i = 0; i < noteLen && (startIdx + i) < totalSamples; i++) {
        final double t = i / _sampleRate;
        phase += 2.0 * math.pi * freq / _sampleRate;
        final double env = t < 0.02
            ? (t / 0.02) * 0.20
            : 0.20 * math.pow(0.004, ((t - 0.02) / 0.34).clamp(0.0, 1.0));
        mix[startIdx + i] += math.sin(phase) * env;
      }
    }
    _wordCompleteCache = _encodeWav(mix);
    return _wordCompleteCache!;
  }

  /// Soft downward whistle when a target balloon falls past the bottom.
  Uint8List missLife() {
    if (_missLifeCache != null) return _missLifeCache!;
    const double durationSec = 0.26;
    final int totalSamples = (_sampleRate * durationSec).round();
    final Float64List mix = Float64List(totalSamples);
    double phase = 0;
    for (int i = 0; i < totalSamples; i++) {
      final double frac = (i / (_sampleRate * 0.24)).clamp(0.0, 1.0);
      final double freq = 420.0 * math.pow(185.0 / 420.0, frac);
      phase += 2.0 * math.pi * freq / _sampleRate;
      final double gain = 0.20 * math.pow(0.005, i / totalSamples);
      mix[i] = math.sin(phase) * gain;
    }
    _missLifeCache = _encodeWav(mix);
    return _missLifeCache!;
  }

  /// Celebratory 4-note round victory fanfare.
  Uint8List roundVictory() {
    if (_roundVictoryCache != null) return _roundVictoryCache!;
    const sequence = [
      (523.25, 0.00, 0.14),
      (659.25, 0.10, 0.14),
      (783.99, 0.20, 0.14),
      (1046.50, 0.32, 0.48),
    ];
    const double durationSec = 0.84;
    final int totalSamples = (_sampleRate * durationSec).round();
    final Float64List mix = Float64List(totalSamples);

    for (final (freq, delay, dur) in sequence) {
      final int startIdx = (_sampleRate * delay).round();
      final int noteLen = (_sampleRate * dur).round();
      double phase = 0;
      for (int i = 0; i < noteLen && (startIdx + i) < totalSamples; i++) {
        final double t = i / _sampleRate;
        phase += 2.0 * math.pi * freq / _sampleRate;
        final double env = t < 0.02
            ? (t / 0.02) * 0.22
            : 0.22 * math.pow(0.004, ((t - 0.02) / (dur - 0.02)).clamp(0.0, 1.0));
        mix[startIdx + i] += _triangleWave(phase) * env;
      }
    }
    _roundVictoryCache = _encodeWav(mix);
    return _roundVictoryCache!;
  }

  double _triangleWave(double phase) {
    final double norm = (phase / (2.0 * math.pi)) % 1.0;
    if (norm < 0.25) return norm * 4.0;
    if (norm < 0.75) return 2.0 - norm * 4.0;
    return norm * 4.0 - 4.0;
  }

  Uint8List _encodeWav(Float64List samples) {
    final int dataSize = samples.length * 2;
    final ByteData buffer = ByteData(44 + dataSize);

    // RIFF header
    _writeAscii(buffer, 0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    _writeAscii(buffer, 8, 'WAVE');

    // fmt chunk
    _writeAscii(buffer, 12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM
    buffer.setUint16(20, 1, Endian.little); // Linear PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);

    // data chunk
    _writeAscii(buffer, 36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < samples.length; i++) {
      final double clamped = samples[i].clamp(-0.98, 0.98);
      final int pcm = (clamped * 32767.0).round();
      buffer.setInt16(44 + i * 2, pcm, Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  void _writeAscii(ByteData data, int offset, String text) {
    for (int i = 0; i < text.length; i++) {
      data.setUint8(offset + i, text.codeUnitAt(i));
    }
  }
}
