import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class EdgeTtsResult {
  final Uint8List audioBytes;
  final List<List<int>> wordBoundaries;

  const EdgeTtsResult({
    required this.audioBytes,
    required this.wordBoundaries,
  });
}

/// Direct standalone Microsoft Edge Neural TTS client (en-IN-PrabhatNeural / Arjun).
/// Works directly from Android/iOS/Desktop with zero backend server dependency and
/// returns both MP3 audio bytes and exact millisecond [startMs, endMs] WordBoundary timings.
class EdgeTtsClient {
  static const String _trustedClientToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const String _wssBase =
      'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1';
  static const String _edgeCopyright =
      'Copyright (C) Microsoft Corporation. All rights reserved.';
  static const String _secMsGecVersion = '2-143.0.3650.96';
  static const String _voiceName = 'en-IN-PrabhatNeural';
  static const String _outputFormat = 'audio-24khz-48kbitrate-mono-mp3';

  static int _clockOffsetMs = 0;
  static final Random _rng = Random.secure();

  // --- Exact 32-bit unsigned helpers (safe on both 64-bit Dart VM & JS) ---
  static int _u32(int v) => v & 0xFFFFFFFF;

  static int _mul32(int a, int b) {
    final al = a & 0xFFFF;
    final ah = (a >> 16) & 0xFFFF;
    final bl = b & 0xFFFF;
    final bh = (b >> 16) & 0xFFFF;
    return _u32(al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16));
  }

  static int _swap16(int v) {
    final u = _u32(v);
    return _u32((u << 16) | (u >> 16));
  }

  static int _swapTerm(int word, int key, int sw, int ss, int sp) {
    final sum = _u32(_mul32(word, key) + _mul32(_swap16(word), sw));
    final product = _mul32(_swap16(sum), ss);
    return _u32(_mul32(_swap16(product), sp) + product);
  }

  static int _swapAndMultiply(int value, List<int> multipliers) {
    var v = _u32(value);
    for (final m in multipliers) {
      v = _mul32(_swap16(v), m);
    }
    return v;
  }

  static String _toUpperHex(Uint8List bytes) {
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString().toUpperCase();
  }

  static String _generateSecMsGecV2() {
    final nowSec = (DateTime.now().millisecondsSinceEpoch + _clockOffsetMs) ~/ 1000;
    final ticks = nowSec + 11644473600;
    final rounded = ticks - (ticks % 300);
    final windowsTicks = rounded * 10000000;
    final messageBytes = utf8.encode('$_edgeCopyright$windowsTicks$_trustedClientToken');
    final digest = Uint8List.fromList(sha256.convert(messageBytes).bytes);

    final digestView = ByteData.sublistView(digest);
    final firstKey = _u32(digestView.getUint32(0, Endian.little) | 1);
    final secondKey = _u32(digestView.getUint32(4, Endian.little) | 1);

    final paddedLen = ((messageBytes.length + 7) ~/ 8) * 8;
    final padded = Uint8List(paddedLen)..setAll(0, messageBytes);
    final words = ByteData.sublistView(padded);

    int swapSum = 0;
    int lastSwap = 0;
    int mix = 0;
    int mixSum = 0;

    const mixFirst = [0xCF98B111, 0x87085B9F, 0x12CEB96D, 0x257E1D83];
    const mixSecond = [0xA27416F5, 0xD38396FF, 0x7C932B89, 0xBFA49F69];

    for (int offset = 0; offset < paddedLen; offset += 8) {
      final firstWord = words.getUint32(offset, Endian.little);
      final secondWord = words.getUint32(offset + 4, Endian.little);
      final firstSwap = _swapTerm(firstWord, firstKey, 0xEF0569FB, 0x76F50F34, 0xC3EFEA97);
      lastSwap = _swapTerm(secondWord, secondKey, 0xC31713DB, 0x1881CE3C, 0x35BD1EC9);
      swapSum = _u32(swapSum + firstSwap + lastSwap);
      mix = _swapAndMultiply(_mul32(_u32(mix + firstWord), firstKey), mixFirst);
      mixSum = _u32(mixSum + mix);
      mix = _swapAndMultiply(_mul32(_u32(mix + secondWord), secondKey), mixSecond);
      mixSum = _u32(mixSum + mix);
    }

    final checksum = Uint8List(8);
    final csView = ByteData.sublistView(checksum);
    csView.setUint32(0, _u32(lastSwap ^ mix), Endian.little);
    csView.setUint32(4, _u32(swapSum ^ mixSum), Endian.little);

    return '${_toUpperHex(checksum)}-${_toUpperHex(digest)}';
  }

  static String _randomHex(int byteCount) {
    final sb = StringBuffer();
    for (int i = 0; i < byteCount; i++) {
      sb.write(_rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  static String _randomUuid() {
    final h = _randomHex(16);
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-4${h.substring(13, 16)}-a${h.substring(17, 20)}-${h.substring(20, 32)}';
  }

  static int _indexOfBytes(Uint8List haystack, List<int> needle) {
    if (needle.isEmpty || haystack.length < needle.length) return -1;
    for (int i = 0; i <= haystack.length - needle.length; i++) {
      bool match = true;
      for (int j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) {
          match = false;
          break;
        }
      }
      if (match) return i;
    }
    return -1;
  }

  static String _escapeXml(String input) {
    return input
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('–', ', ')
        .replaceAll('—', ', ')
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  /// Synthesizes Indian-English Arjun neural voice (en-IN-PrabhatNeural) directly over WSS.
  /// Returns MP3 bytes + exact millisecond WordBoundary [startMs, endMs] pairs.
  static Future<EdgeTtsResult?> synthesize(
    String text, {
    String pitch = '+6Hz',
    String rate = '-2%',
    bool wordBoundaries = false,
    Duration timeout = const Duration(seconds: 7),
    bool allowClockRetry = true,
  }) async {
    final connId = _randomUuid();
    final secMsGec = _generateSecMsGecV2();
    final url =
        '$_wssBase?TrustedClientToken=$_trustedClientToken&Sec-MS-GEC=$secMsGec&Sec-MS-GEC-Version=$_secMsGecVersion&ConnectionId=$connId';

    WebSocket? ws;
    try {
      ws = await WebSocket.connect(
        url,
        headers: const {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0',
          'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
        },
      ).timeout(const Duration(seconds: 4));
    } catch (err) {
      // If device clock is skewed, Edge returns 403; sync once with standard HTTP Date header
      if (allowClockRetry) {
        final synced = await _trySyncClock();
        if (synced) {
          return synthesize(
            text,
            pitch: pitch,
            rate: rate,
            wordBoundaries: wordBoundaries,
            timeout: timeout,
            allowClockRetry: false,
          );
        }
      }
      return null;
    }

    final completer = Completer<EdgeTtsResult?>();
    final audioBuilder = BytesBuilder(copy: false);
    final boundaries = <List<int>>[];
    final audioDelim = utf8.encode('Path:audio\r\n');
    final requestId = _randomHex(16);

    Timer? timeoutTimer;
    StreamSubscription<dynamic>? sub;

    void finish(EdgeTtsResult? res) {
      timeoutTimer?.cancel();
      sub?.cancel();
      try {
        ws?.close();
      } catch (_) {}
      if (!completer.isCompleted) {
        completer.complete(res);
      }
    }

    timeoutTimer = Timer(timeout, () => finish(null));

    sub = ws.listen(
      (dynamic event) {
        if (event is String) {
          if (event.contains('Path:turn.end')) {
            final bytes = audioBuilder.takeBytes();
            finish(bytes.isNotEmpty
                ? EdgeTtsResult(audioBytes: bytes, wordBoundaries: boundaries)
                : null);
          } else if (wordBoundaries && event.contains('Path:audio.metadata')) {
            final idx = event.indexOf('\r\n\r\n');
            if (idx >= 0) {
              try {
                final jsonStr = event.substring(idx + 4);
                final decoded = jsonDecode(jsonStr);
                if (decoded is Map && decoded['Metadata'] is List) {
                  for (final entry in decoded['Metadata'] as List) {
                    if (entry is Map && entry['Type'] == 'WordBoundary') {
                      final data = entry['Data'];
                      if (data is Map) {
                        final off = (data['Offset'] as num?)?.toDouble();
                        final dur = (data['Duration'] as num?)?.toDouble();
                        if (off != null && dur != null) {
                          final startMs = (off / 10000.0).round();
                          final endMs = ((off + dur) / 10000.0).round();
                          boundaries.add([startMs, endMs]);
                        }
                      }
                    }
                  }
                }
              } catch (_) {}
            }
          }
        } else if (event is List<int>) {
          final bytes = event is Uint8List ? event : Uint8List.fromList(event);
          final pos = _indexOfBytes(bytes, audioDelim);
          if (pos >= 0) {
            final start = pos + audioDelim.length;
            if (start < bytes.length) {
              audioBuilder.add(bytes.sublist(start));
            }
          }
        }
      },
      onError: (_) => finish(null),
      onDone: () {
        if (!completer.isCompleted) {
          final bytes = audioBuilder.takeBytes();
          finish(bytes.isNotEmpty
              ? EdgeTtsResult(audioBytes: bytes, wordBoundaries: boundaries)
              : null);
        }
      },
      cancelOnError: true,
    );

    try {
      final configPayload =
          'Content-Type:application/json; charset=utf-8\r\nPath:speech.config\r\n\r\n'
          '{"context":{"synthesis":{"audio":{"metadataoptions":{'
          '"sentenceBoundaryEnabled":"false",'
          '"wordBoundaryEnabled":"${wordBoundaries ? "true" : "false"}"'
          '},"outputFormat":"$_outputFormat"}}}}';
      ws.add(configPayload);

      final safeText = _escapeXml(text);
      final ssml =
          '<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" '
          'xmlns:mstts="https://www.w3.org/2001/mstts" xml:lang="en-IN">'
          '<voice name="$_voiceName">'
          '<prosody pitch="$pitch" rate="$rate" volume="+0%">$safeText</prosody>'
          '</voice></speak>';
      final ssmlPayload =
          'X-RequestId:$requestId\r\nContent-Type:application/ssml+xml\r\nPath:ssml\r\n\r\n$ssml';
      ws.add(ssmlPayload);
    } catch (_) {
      finish(null);
    }

    return completer.future;
  }

  static Future<bool> _trySyncClock() async {
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
      final req = await client.headUrl(Uri.parse('https://speech.platform.bing.com'));
      final res = await req.close();
      final dateHeader = res.headers.value(HttpHeaders.dateHeader);
      client.close(force: true);
      if (dateHeader != null) {
        final serverTime = HttpDate.parse(dateHeader).millisecondsSinceEpoch;
        _clockOffsetMs = serverTime - DateTime.now().millisecondsSinceEpoch;
        return true;
      }
    } catch (_) {}
    return false;
  }
}
