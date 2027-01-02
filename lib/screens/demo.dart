import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../keyboard.dart';
import '../motion.dart';
import '../style.dart';
import 'step.dart';

/// Bars and the keyboard on the drawn phone.
Color _tone(BuildContext context) => Color.lerp(context.shade.soft, context.shade.line, .5)!;
const _said = 'See you tomorrow at three.';

/// A small phone that shows one dictation from the first tap to the finished words.
class Demo extends StatelessWidget {
  const Demo({super.key, required this.way});
  final Way way;

  List<String> get _captions => [
    'Tap a text field',
    way == Way.bubble ? 'Tap the bubble' : 'Tap the microphone',
    'Speak',
    'Tap the check mark',
    'Your words are in',
  ];
  static const _starts = [0.0, 1.9, 3.8, 6.6, 8.2];

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Tap a text field, tap ${way == Way.bubble ? 'the bubble' : 'the microphone'}, speak, then tap the check mark. Your words are in.',
    child: ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 300 / 412,
        child: FittedBox(
          child: SizedBox(
            width: 300,
            height: 412,
            child: MediaQuery.withNoTextScaling(child: Loop(seconds: 10.5, rest: 7, builder: _scene)),
          ),
        ),
      ),
    ),
  );

  Widget _scene(BuildContext context, double time) {
    final phase = _starts.lastIndexWhere((start) => time >= start);
    return Column(
      children: [
        SizedBox(
          height: 34,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(_captions[phase], key: ValueKey(phase), style: context.shade.heading.copyWith(fontSize: 23)),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _captions.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 16,
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                  color: i <= phase ? context.shade.ink : context.shade.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(child: _phone(context, phase, time)),
      ],
    );
  }

  Widget _phone(BuildContext context, int phase, double time) {
    final typing = phase > 0;
    final talking = phase == 2 || phase == 3;
    final words = _said.split(' ');
    final said = phase < 2 ? 0 : (phase > 2 ? words.length : ((time - 4.2) / .42).floor().clamp(0, words.length));
    final keyboard = way == Way.keyboard;
    const slide = Duration(milliseconds: 420);
    final target = switch (phase) {
      0 => const Offset(130, 302),
      1 => keyboard ? const Offset(130, 285) : const Offset(231, 107),
      _ => keyboard ? const Offset(214, 322) : const Offset(231, 107),
    };
    // Open at the bottom, where the phone goes on.
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        maxHeight: 400,
        child: Container(
          width: 264,
          height: 400,
          decoration: BoxDecoration(color: context.shade.page, borderRadius: BorderRadius.circular(32)),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: context.shade.ink, width: 2.5),
            borderRadius: BorderRadius.circular(32),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              const Positioned(left: 20, top: 22, child: _Heard(width: 96)),
              const Positioned(left: 20, top: 54, child: _Heard(width: 140)),
              AnimatedPositioned(
                duration: slide,
                curve: easeOut,
                left: 14,
                right: 14,
                top: typing ? 142 : 280,
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: context.shade.soft,
                    border: Border.all(color: typing ? context.shade.ink : context.shade.line, width: 1.5),
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: Text(
                    said == 0 ? (typing ? '|' : 'Message') : words.take(said).join(' '),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.3,
                      color: said == 0 ? context.shade.muted : context.shade.ink,
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: slide,
                curve: easeOut,
                left: 0,
                right: 0,
                top: typing ? 200 : 400,
                height: 200,
                child: keyboard ? _VoiceKeys(talking: talking) : const _LetterKeys(),
              ),
              if (!keyboard)
                Positioned(
                  right: 14,
                  top: 88,
                  child: AnimatedScale(
                    scale: typing ? 1 : .9,
                    duration: slide,
                    curve: easeOut,
                    child: AnimatedOpacity(
                      opacity: typing ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: DemoBubble(talking: talking),
                    ),
                  ),
                ),
              AnimatedPositioned(
                duration: slide,
                curve: easeInOut,
                left: target.dx - 26,
                top: target.dy - 26,
                child: AnimatedOpacity(
                  opacity: phase == 2 || phase == 4 ? 0 : 1,
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x558A8A8A),
                      border: Border.all(color: const Color(0xFF8A8A8A), width: 1.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heard extends StatelessWidget {
  const _Heard({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 26,
    decoration: BoxDecoration(color: _tone(context), borderRadius: BorderRadius.circular(13)),
  );
}

/// The bubble as it looks on the phone: the app's icon that opens into ✕, the voice, ✓.
class DemoBubble extends StatelessWidget {
  const DemoBubble({super.key, required this.talking});
  final bool talking;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 260),
    curve: easeOut,
    width: talking ? 124 : 38,
    height: 38,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: ink, width: 1.5),
      borderRadius: BorderRadius.circular(12),
    ),
    clipBehavior: Clip.antiAlias,
    child: talking
        ? OverflowBox(
            maxWidth: 121,
            alignment: Alignment.centerRight,
            child: Row(
              children: [
                const SizedBox(width: 34, child: SignIcon(Sign.close, size: 16, color: ink)),
                const Expanded(
                  child: SizedBox(height: 24, child: LineWave(color: ink)),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(8)),
                  child: const SignIcon(Sign.check, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 5),
              ],
            ),
          )
        : const Center(child: Logo(width: 23)),
  );
}

class _LetterKeys extends StatelessWidget {
  const _LetterKeys();

  static Widget _key(BuildContext context, double width) => Container(
    width: width,
    height: 30,
    margin: const EdgeInsets.symmetric(horizontal: 2),
    decoration: BoxDecoration(color: context.shade.raised, borderRadius: BorderRadius.circular(4)),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _tone(context),
    child: Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        children: [
          for (final keys in const [10, 9, 7])
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [for (var i = 0; i < keys; i++) _key(context, 21)],
              ),
            ),
          _key(context, 132),
        ],
      ),
    ),
  );
}

/// The voice keyboard as it looks on the phone: black while it listens.
class _VoiceKeys extends StatelessWidget {
  const _VoiceKeys({required this.talking});
  final bool talking;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 260),
    color: talking ? (context.shade.page == Colors.black ? Colors.black : ink) : _tone(context),
    child: Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 10,
          child: Text(
            talking ? 'Listening' : '',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, height: 1.2, color: Colors.white),
          ),
        ),
        if (talking) ...const [
          Positioned(left: 26, right: 26, top: 32, height: 66, child: DotWave(columns: 21, color: Colors.white)),
          Positioned(left: 26, top: 100, child: Disc(Sign.close, color: Color(0xFF333333))),
          Positioned(
            right: 26,
            top: 100,
            child: Disc(Sign.check, color: Colors.white, mark: ink),
          ),
        ] else
          const Positioned(left: 0, right: 0, top: 51, child: Center(child: Disc(Sign.mic, size: 68))),
      ],
    ),
  );
}
