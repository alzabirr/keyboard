import 'package:material_ui/material_ui.dart';

import '../keyboard.dart';
import '../motion.dart';
import '../style.dart';

const _grey = Color(0xFF2B2B2B);
const _soft = Color(0xFF9A9A9A);

/// One sentence per language, used wherever the app shows what talking looks like.
String sample(Language language) => switch (language.code) {
  'bn' => 'কাল বিকেল তিনটায় দেখা হবে।',
  _ => 'See you tomorrow at three.',
};

/// A small phone that shows one dictation from the first tap to the finished words.
class Demo extends StatelessWidget {
  const Demo({super.key, required this.way, required this.language});
  final Way way;
  final Language language;

  static const _captions = [
    'Tap a text field',
    'Tap the microphone',
    'Speak',
    'Tap the check mark',
    'Your words are in',
  ];
  static const _starts = [0.0, 1.9, 3.8, 6.6, 8.2];

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Tap a text field, tap the microphone, speak, then tap the check mark. Your words are in.',
    child: ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: ink,
          child: AspectRatio(
            aspectRatio: 312 / 316,
            child: FittedBox(
              child: SizedBox(
                width: 312,
                height: 316,
                child: MediaQuery.withNoTextScaling(child: Loop(seconds: 10.5, rest: 7, builder: _scene)),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _scene(BuildContext context, double time) {
    final phase = _starts.lastIndexWhere((start) => time >= start);
    final typing = phase > 0;
    final talking = phase == 2 || phase == 3;
    final words = sample(language).split(' ');
    final said = phase < 2 ? 0 : (phase > 2 ? words.length : ((time - 4.2) / .42).floor().clamp(0, words.length));
    final keyboard = way == Way.keyboard;
    const slide = Duration(milliseconds: 420);
    final fieldTop = typing ? (keyboard ? 136.0 : 160.0) : 254.0;
    final target = switch (phase) {
      0 => const Offset(156, 273),
      1 => keyboard ? const Offset(156, 256) : const Offset(238, 134),
      _ => keyboard ? const Offset(228, 256) : const Offset(238, 134),
    };
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 18,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              _captions[phase],
              key: ValueKey(phase),
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'serif', fontSize: 24, height: 1.2, color: Colors.white),
            ),
          ),
        ),
        Positioned(
          left: 46,
          top: 64,
          width: 220,
          height: 300,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(28),
            ),
          ),
        ),
        const Positioned(left: 62, top: 84, child: _Said(width: 74)),
        const Positioned(left: 62, top: 108, child: _Said(width: 104)),
        AnimatedPositioned(
          duration: slide,
          curve: easeOut,
          left: 60,
          width: 192,
          top: fieldTop,
          child: Container(
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: _grey,
              border: Border.all(color: typing ? Colors.white : const Color(0xFF555555)),
              borderRadius: BorderRadius.circular(19),
            ),
            child: said == 0
                ? Text(typing ? '|' : 'Message', style: const TextStyle(fontSize: 13, height: 1.4, color: _soft))
                : Text(
                    words.take(said).join(' '),
                    maxLines: 2,
                    style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.white),
                  ),
          ),
        ),
        AnimatedPositioned(
          duration: slide,
          curve: easeOut,
          left: 48,
          width: 216,
          top: typing ? (keyboard ? 196 : 218) : 320,
          height: 124,
          child: keyboard ? _VoiceKeys(talking: talking, language: language) : const _LetterKeys(),
        ),
        if (!keyboard)
          Positioned(
            right: 56,
            top: 116,
            child: AnimatedScale(
              scale: typing ? 1 : .9,
              duration: slide,
              curve: easeOut,
              child: AnimatedOpacity(
                opacity: typing ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: _Capsule(talking: talking),
              ),
            ),
          ),
        AnimatedPositioned(
          duration: slide,
          curve: easeInOut,
          left: target.dx - 32,
          top: target.dy - 32,
          child: AnimatedOpacity(
            opacity: phase == 2 || phase == 4 ? 0 : 1,
            duration: const Duration(milliseconds: 220),
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x338A8A8A),
                border: Border.all(color: keyboard && typing ? ink : Colors.white, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Said extends StatelessWidget {
  const _Said({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 18,
    decoration: BoxDecoration(color: _grey, borderRadius: BorderRadius.circular(9)),
  );
}

/// The bubble as it looks on the phone: a round microphone that opens into ✕, dots, ✓.
class _Capsule extends StatelessWidget {
  const _Capsule({required this.talking});
  final bool talking;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 260),
    curve: easeOut,
    width: talking ? 128 : 36,
    height: 36,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
    clipBehavior: Clip.antiAlias,
    child: talking
        ? const OverflowBox(
            maxWidth: 128,
            alignment: Alignment.centerRight,
            child: Row(
              children: [
                SizedBox(width: 36, child: Icon(Icons.close, size: 18, color: ink)),
                Expanded(
                  child: SizedBox(height: 24, child: DotWave(columns: 11, color: ink)),
                ),
                SizedBox(width: 36, child: Icon(Icons.check, size: 20, color: ink)),
              ],
            ),
          )
        : const Icon(Icons.mic_none, size: 20, color: ink),
  );
}

class _LetterKeys extends StatelessWidget {
  const _LetterKeys();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Column(
      children: [
        for (final row in const ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'])
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final key in row.split(''))
                  Container(
                    width: 17,
                    height: 24,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _grey, borderRadius: BorderRadius.circular(4)),
                    child: Text(key, style: const TextStyle(fontSize: 11, height: 1, color: Colors.white)),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// The voice keyboard as it looks on the phone.
class _VoiceKeys extends StatelessWidget {
  const _VoiceKeys({required this.talking, required this.language});
  final bool talking;
  final Language language;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF4F4F4),
    child: Stack(
      children: [
        Positioned(
          left: 12,
          top: 9,
          child: Text(
            talking ? 'Listening' : language.ownName,
            style: const TextStyle(fontSize: 11, height: 1.2, color: ink),
          ),
        ),
        Positioned(
          left: 58,
          top: 22,
          width: 100,
          height: 76,
          child: talking
              ? const DotWave(columns: 13, color: ink)
              : Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
                    child: const Icon(Icons.mic_none, size: 24, color: Colors.white),
                  ),
                ),
        ),
        for (final (left, icon, dark) in const [(18.0, Icons.close, false), (162.0, Icons.check, true)])
          Positioned(
            left: left,
            top: 42,
            child: AnimatedOpacity(
              opacity: talking ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: dark ? ink : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF8A8A8A)),
                ),
                child: Icon(icon, size: 18, color: dark ? Colors.white : ink),
              ),
            ),
          ),
      ],
    ),
  );
}
