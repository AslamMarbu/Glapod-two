import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/audio_service.dart';
import '../services/points_engine.dart';
import '../theme/edmaster_theme.dart';

class ParentInsightsScreen extends StatefulWidget {
  final EdMasterProgressStore store;
  final EdMasterAudioService audio;
  final VoidCallback onProgressUpdated;
  final Future<void> Function() onResetAll;

  const ParentInsightsScreen({
    super.key,
    required this.store,
    required this.audio,
    required this.onProgressUpdated,
    required this.onResetAll,
  });

  @override
  State<ParentInsightsScreen> createState() => _ParentInsightsScreenState();
}

class _ParentInsightsScreenState extends State<ParentInsightsScreen> {
  bool _unlocked = false;
  late int _a;
  late int _b;
  final TextEditingController _gateCtrl = TextEditingController();
  late final TextEditingController _nameCtrl;
  String? _gateError;

  @override
  void initState() {
    super.initState();
    final rng = math.Random();
    _a = 3 + rng.nextInt(6);
    _b = 2 + rng.nextInt(6);
    _nameCtrl = TextEditingController(text: widget.store.childName);
  }

  @override
  void dispose() {
    _gateCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_unlocked) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: ToyCard(
              borderColor: const Color(0xFF10B981),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.shield_rounded,
                      size: 32,
                      color: Color(0xFF059669),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Parent Gate',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Solve this quick math check to open Parent Insights.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$_a + $_b = ?',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _gateCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    decoration: InputDecoration(
                      hintText: 'Answer',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  if (_gateError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _gateError!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFE11D48),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ToyButton(
                    color: const Color(0xFF10B981),
                    lipColor: const Color(0xFF047857),
                    height: 48,
                    onTap: () {
                      final ans = int.tryParse(_gateCtrl.text.trim());
                      if (ans == _a + _b) {
                        widget.audio.playStrokeComplete();
                        setState(() {
                          _unlocked = true;
                          _gateError = null;
                        });
                      } else {
                        widget.audio.playOffTrack();
                        setState(() => _gateError = 'Try again!');
                      }
                    },
                    child: const Text(
                      'Unlock Dashboard',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final store = widget.store;
    final masteredLetters = store.letters.values
        .where((l) => l.upperCompleted && l.lowerCompleted)
        .length;
    final completedNumbers =
        store.numbers.values.where((n) => n.completed).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        const Text(
          'Parent Insights',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Track handwriting progress across Letters A–Z and Numbers 1–100.',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 16),

        // KPI Cards
        Row(
          children: [
            Expanded(
              child: ToyCard(
                borderColor: const Color(0xFFF43F5E),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LETTERS A–Z',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFE11D48),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${store.totalLetterPoints} pts',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '$masteredLetters/26 mastered · ${store.totalLetterStars} ★',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ToyCard(
                borderColor: const Color(0xFFF97316),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NUMBERS 1–100',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFEA580C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${store.totalNumberPoints} pts',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '$completedNumbers/100 done · ${store.totalNumberStars} ★',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Child Profile Name
        ToyCard(
          borderColor: const Color(0xFF38BDF8),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Child Profile Name',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ToyButton(
                    color: const Color(0xFF0EA5E9),
                    lipColor: const Color(0xFF0369A1),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    onTap: () async {
                      final next = _nameCtrl.text.trim();
                      if (next.isNotEmpty) {
                        store.childName = next;
                        await store.save();
                        widget.audio.playStrokeComplete();
                        widget.onProgressUpdated();
                      }
                    },
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Visual A-Z Mastery Chips
        ToyCard(
          borderColor: const Color(0xFFA855F7),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'A–Z Letter Mastery',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: store.letters.values.map((lp) {
                  final done = lp.upperCompleted && lp.lowerCompleted;
                  return Container(
                    width: 52,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: done
                          ? const Color(0xFFD1FAE5)
                          : lp.unlocked
                              ? const Color(0xFFE0F2FE)
                              : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: done
                            ? const Color(0xFF10B981)
                            : lp.unlocked
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFFCBD5E1),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          lp.letter,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${lp.totalPoints}p',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        ToyButton(
          color: const Color(0xFFF43F5E),
          lipColor: const Color(0xFFBE123C),
          height: 50,
          onTap: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                title: const Text(
                  'Reset All Progress?',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                content: const Text(
                  'This clears all earned points, stars, and unlocked letters & numbers back to A and 1.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF43F5E),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Reset Everything'),
                  ),
                ],
              ),
            );
            if (confirm == true) {
              await widget.onResetAll();
            }
          },
          child: const Text(
            'Reset All Learning Progress',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
