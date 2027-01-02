import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../keyboard.dart';
import '../motion.dart';
import '../style.dart';
import 'demo.dart';
import 'step.dart';

const _said = 'I will be home by eight.';
const _accent = Color(0xFFDAD0F8);

/// The black card that the phone stands on.
const phoneCard = Color(0xFF1A1A1A);

/// The page of setup before [HowPage]: what the bubble looks like.
class BubblePage extends StatelessWidget {
  const BubblePage({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => _Page(
    onPressed: onPressed,
    top: const Padding(
      padding: EdgeInsets.only(top: 14),
      child: Text.rich(
        TextSpan(
          text: 'Use Wave Text in any app\nwith the ',
          children: [
            TextSpan(
              text: 'Bubble',
              style: TextStyle(fontWeight: FontWeight.w700, color: ink),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 20, height: 1.4, color: Color(0xFF333333)),
      ),
    ),
    middle: ExcludeSemantics(
      child: Center(
        // Comes up once, while the page before fades out.
        child: TweenAnimationBuilder(
          tween: Tween(begin: .6, end: 1.0),
          duration: still(context) ? Duration.zero : const Duration(milliseconds: 800),
          curve: const Interval(.25, 1, curve: Curves.easeOutBack),
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: const RepaintBoundary(child: Loop(seconds: 3, rest: 1.6, builder: _Calling.at)),
        ),
      ),
    ),
  );
}

/// The bubble gives a little, as if tapped, and short strokes spring out around it.
class _Calling extends StatelessWidget {
  const _Calling({required this.time});
  final double time;

  static Widget at(BuildContext context, double time) => _Calling(time: time);

  double _between(double from, double to, Curve curve) =>
      curve.transform(((time - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final press = _between(.7, .85, Curves.easeOut) - _between(.85, 1.15, Curves.easeOut);
    return CustomPaint(
      painter: _Strokes(
        out: _between(.85, 1.45, easeOut),
        shown: _between(.85, 1.05, Curves.linear) - _between(2.2, 2.7, Curves.easeInOut),
      ),
      child: SizedBox.square(
        dimension: 210,
        child: Center(
          child: Transform.scale(
            scale: 1 - .07 * press,
            child: Container(
              width: 92,
              height: 92,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(28)),
              child: const Logo(width: 54),
            ),
          ),
        ),
      ),
    );
  }
}

class _Strokes extends CustomPainter {
  const _Strokes({required this.out, required this.shown});
  final double out;
  final double shown;

  @override
  void paint(Canvas canvas, Size size) {
    if (shown <= 0) return;
    final paint = Paint()
      ..color = const Color(0xFF9B86DC).withValues(alpha: shown)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final start = 62 + 22 * out;
    canvas.translate(size.width / 2, size.height / 2);
    for (var i = 0; i < 8; i++) {
      canvas.drawLine(Offset(0, -start), Offset(0, -start - 13 * out), paint);
      canvas.rotate(pi / 4);
    }
  }

  @override
  bool shouldRepaint(_Strokes old) => old.out != out || old.shown != shown;
}

/// The page of setup that shows one dictation with the bubble: the lower part of a phone on a black card.
class HowPage extends StatelessWidget {
  const HowPage({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => _Page(
    onPressed: onPressed,
    top: Padding(
      padding: const EdgeInsets.only(top: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: const AspectRatio(aspectRatio: 1, child: TalkingPhone(way: Way.bubble)),
      ),
    ),
  );
}

/// What both pages share, so that the heading and the button stay where they are.
class _Page extends StatelessWidget {
  const _Page({required this.onPressed, required this.top, this.middle = const SizedBox()});
  final VoidCallback onPressed;
  final Widget top;
  final Widget middle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'How it works',
                      textAlign: TextAlign.center,
                      style: heading.copyWith(fontSize: 32, height: 1.15),
                    ),
                  ),
                  top,
                ],
              ),
              middle,
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: SetupButton('Next', onPressed: onPressed),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One dictation on the lower part of a phone, from the first tap to the finished words.
class TalkingPhone extends StatelessWidget {
  const TalkingPhone({super.key, required this.way});
  final Way way;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Tap the ${way == Way.bubble ? 'bubble' : 'microphone'}, speak, then tap the check mark. Your words are in.',
    child: ExcludeSemantics(
      child: FittedBox(
        child: MediaQuery.withNoTextScaling(
          child: RepaintBoundary(
            child: Loop(
              seconds: 9,
              rest: 5.8,
              builder: (context, time) => _Phone(way: way, time: time),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Phone extends StatelessWidget {
  const _Phone({required this.way, required this.time});
  final Way way;
  final double time;

  /// The bubble or the keyboard is there from the start. Then it is tapped, hears the words, and is tapped again.
  static const _starts = [0.0, 1.0, 2.5, 5.5, 7.0];

  /// One word for each moment, right above what it is about.
  static const _hints = ['', 'Tap', 'Speak', 'Done', ''];
  static const _fade = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final phase = _starts.lastIndexWhere((start) => time >= start);
    final words = _said.split(' ');
    final said = switch (phase) {
      < 2 => 0,
      2 => ((time - 2.8) / .38).floor().clamp(0, words.length),
      _ => words.length,
    };
    final bubble = way == Way.bubble;
    final talking = phase == 2 || phase == 3;
    // The middle of what is tapped.
    final target = bubble ? const Offset(258, 87) : (phase < 2 ? _VoiceKeys.microphone : _VoiceKeys.check);
    return Container(
      width: 408,
      height: 408,
      decoration: BoxDecoration(color: phoneCard, borderRadius: BorderRadius.circular(30)),
      clipBehavior: Clip.antiAlias,
      // Begins above the card, so only its lower end is seen.
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        minWidth: 0,
        minHeight: 0,
        maxHeight: 500,
        child: Container(
          width: 302,
          height: 474,
          margin: const EdgeInsets.only(bottom: 26),
          padding: const EdgeInsets.fromLTRB(2.5, 92, 2.5, 2.5),
          decoration: BoxDecoration(color: phoneCard, borderRadius: BorderRadius.circular(38)),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 2.5),
            borderRadius: BorderRadius.circular(38),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                left: 16,
                top: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2A2A2A),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                      bottomLeft: Radius.circular(5),
                    ),
                  ),
                  child: const Text(
                    'When are you back?',
                    style: TextStyle(fontSize: 15, height: 1.3, color: Color(0xFFC9C9C9)),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                top: 18,
                child: AnimatedSwitcher(
                  duration: _fade,
                  layoutBuilder: (now, before) => Stack(alignment: Alignment.centerRight, children: [...before, ?now]),
                  child: Text(
                    _hints[phase],
                    key: ValueKey(phase),
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.2,
                      letterSpacing: -.5,
                      fontWeight: FontWeight.w700,
                      color: _accent,
                    ),
                  ),
                ),
              ),
              if (bubble)
                Positioned(
                  right: 14,
                  top: 62,
                  height: 50,
                  child: FittedBox(
                    alignment: Alignment.centerRight,
                    child: DemoBubble(talking: talking),
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                top: 122,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 17),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B2B2B),
                    border: Border.all(color: const Color(0xFF6B6B6B), width: 1.5),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: words.take(said).join(' ')),
                        const TextSpan(
                          text: '|',
                          style: TextStyle(color: _accent, fontWeight: FontWeight.w300),
                        ),
                        if (said == 0)
                          const TextSpan(
                            text: 'Message',
                            style: TextStyle(color: Color(0xFF8F8F8F)),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    style: const TextStyle(fontSize: 16.5, height: 1.3, color: Colors.white),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 178,
                bottom: 0,
                child: bubble ? const _Keys() : _VoiceKeys(talking: talking),
              ),
              Positioned(
                left: target.dx - 31,
                top: target.dy - 31,
                child: AnimatedScale(
                  scale: phase == 1 || phase == 3 ? 1 : 1.3,
                  duration: const Duration(milliseconds: 320),
                  curve: easeOut,
                  child: AnimatedOpacity(
                    opacity: phase == 1 || phase == 3 ? 1 : 0,
                    duration: _fade,
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x808E7FD0),
                        border: Border.all(color: lilac, width: 2),
                      ),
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

/// An ordinary keyboard in the dark, drawn once.
class _Keys extends StatelessWidget {
  const _Keys();

  static Widget _key(Widget? child, {int wide = 10, bool grey = false}) => Expanded(
    flex: wide,
    child: Container(
      height: 39,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: grey ? const Color(0xFF3D3D3D) : const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(7),
      ),
      child: child,
    ),
  );

  static Widget _sign(Sign sign) => SignIcon(sign, size: 18, color: const Color(0xFFDDDDDD));

  static List<Widget> _letters(String row) => [
    for (final letter in row.split(''))
      _key(Text(letter, style: const TextStyle(fontSize: 17, height: 1.2, color: Color(0xFFF2F2F2)))),
  ];

  static Widget _row(List<Widget> keys, {double inset = 0}) => Padding(
    padding: EdgeInsets.fromLTRB(inset, 0, inset, 6),
    child: Row(children: keys),
  );

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ColoredBox(
      color: const Color(0xFF1A1A1A),
      child: OverflowBox(
        alignment: Alignment.topCenter,
        maxHeight: double.infinity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(3, 10, 3, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _row(_letters('qwertyuiop')),
              _row(_letters('asdfghjkl'), inset: 14),
              _row([
                _key(_sign(Sign.shift), wide: 15, grey: true),
                ..._letters('zxcvbnm'),
                _key(_sign(Sign.erase), wide: 15, grey: true),
              ]),
              _row([
                _key(
                  const Text('123', style: TextStyle(fontSize: 14, height: 1.2, color: Color(0xFFDDDDDD))),
                  wide: 16,
                  grey: true,
                ),
                ..._letters(','),
                _key(null, wide: 50),
                ..._letters('.'),
                _key(_sign(Sign.enter), wide: 16, grey: true),
              ]),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The voice keyboard in the dark: a big microphone, and black with the voice while it listens.
class _VoiceKeys extends StatelessWidget {
  const _VoiceKeys({required this.talking});
  final bool talking;

  /// Where its buttons are on the phone.
  static const microphone = Offset(148.5, 297);
  static const check = Offset(251, 333);

  static Widget _pill(Sign sign, String text, {Color? color}) => Container(
    height: 27,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        SignIcon(sign, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 12.5, height: 1.2, fontWeight: FontWeight.w600, color: Colors.white),
        ),
      ],
    ),
  );

  static const _ready = Stack(
    children: [
      Positioned(left: 78.5, top: 49, width: 140, height: 140, child: CustomPaint(painter: _Rings())),
      Positioned(
        left: 112.5,
        top: 83,
        child: Disc(Sign.mic, size: 72, color: Colors.white, mark: ink),
      ),
      Positioned(
        left: 16,
        top: 94,
        child: Disc(Sign.enter, size: 50, color: _raised, mark: Colors.white),
      ),
      Positioned(
        right: 16,
        top: 94,
        child: Disc(Sign.erase, size: 50, color: _raised, mark: Colors.white),
      ),
    ],
  );
  static const _raised = Color(0xFF444444);

  static const _listening = Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: 14,
        child: Text(
          'Listening in English',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14.5, height: 1.2, color: Colors.white),
        ),
      ),
      Positioned(left: 20, right: 20, top: 38, height: 82, child: DotWave(columns: 25, color: Colors.white)),
      Positioned(
        left: 18,
        top: 127,
        child: Disc(Sign.close, size: 56, color: Color(0xFF333333), mark: Colors.white),
      ),
      Positioned(
        right: 18,
        top: 127,
        child: Disc(Sign.check, size: 56, color: Colors.white, mark: ink),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 260),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: talking ? Colors.black : const Color(0xFF2C2C2C),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
    ),
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
      child: talking
          ? const KeyedSubtree(key: ValueKey(true), child: _listening)
          : Stack(
              key: const ValueKey(false),
              fit: StackFit.expand,
              children: [
                _ready,
                Positioned(left: 12, top: 10, child: _pill(Sign.globe, 'English', color: _raised)),
                Positioned(right: 8, top: 10, child: _pill(Sign.keyboard, 'Other keyboard')),
              ],
            ),
    ),
  );
}

/// The dots around the microphone.
class _Rings extends CustomPainter {
  const _Rings();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    for (final (far, count, radius) in const [(46.0, 26, 2.1), (55.0, 30, 1.7), (64.0, 34, 1.2)]) {
      for (var i = 0; i < count; i++) {
        canvas.drawCircle(size.center(Offset.fromDirection(2 * pi * i / count, far)), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Rings old) => false;
}
