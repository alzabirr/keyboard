import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../motion.dart';

/// A voice comes in on the left as bars, turns into words in the middle and leaves on the right.
/// All of it rides on one slow wave.
class SpokenWave extends StatefulWidget {
  const SpokenWave({super.key});

  static const height = 150.0;

  @override
  State<SpokenWave> createState() => _SpokenWaveState();
}

class _SpokenWaveState extends State<SpokenWave> {
  /// The first one leaves first.
  static const _phrases = ['Voice becomes text', 'Just say it', 'No more typing', 'In any app'];
  static const _gap = 30.0, _seconds = 9.0;

  List<(TextPainter, double)> _letters = [];
  double _length = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _free();
    final style = TextStyle(
      fontFamily: DefaultTextStyle.of(context).style.fontFamily,
      fontSize: 27,
      height: 1.2,
      fontWeight: FontWeight.w500,
      color: Colors.white,
    );
    var at = 0.0;
    for (final phrase in _phrases.reversed) {
      for (final letter in phrase.characters) {
        final painter = TextPainter(
          text: TextSpan(text: letter, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        _letters.add((painter, at + painter.width / 2));
        at += painter.width + .6;
      }
      at += _gap;
    }
    _length = at;
  }

  void _free() {
    for (final (painter, _) in _letters) {
      painter.dispose();
    }
    _letters = [];
  }

  @override
  void dispose() {
    _free();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox(
        height: SpokenWave.height,
        width: double.infinity,
        child: Loop(
          seconds: _seconds,
          rest: 4,
          builder: (context, time) => CustomPaint(painter: _SpokenPainter(_letters, _length, time / _seconds)),
        ),
      ),
    ),
  );
}

class _SpokenPainter extends CustomPainter {
  const _SpokenPainter(this.letters, this.length, this.part);

  /// Each with the place of its middle on a band of this [length], which goes round and round.
  final List<(TextPainter, double)> letters;
  final double length;

  /// From 0 to 1 in one round. Everything fits into it a whole number of times, so the end meets the beginning.
  final double part;

  static const _between = 13.0, _bar = 5.0, _long = 330.0, _high = 20.0;

  static double _smooth(double v) {
    final t = v.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// How loud each bar is: words with small gaps, never twice the same next to each other.
  static double _loud(int i, int count) {
    final round = 2 * pi * i / count;
    final word = sin(round * 9).abs();
    return 12 + 72 * word * (.45 + .55 * sin(round * 31 + 1).abs());
  }

  double _phase(double x) => 2 * pi * (x / _long - part * 2);

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final middle = size.width * .44;
    final shift = part * length;
    double y(double x) => size.height / 2 - _high * sin(_phase(x));

    canvas.saveLayer(area, Paint());
    final pen = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round;
    final count = (length / _between).round();
    for (var i = 0; i < count; i++) {
      final x = (i * length / count + shift) % length - 20;
      final left = 1 - _smooth((x - middle + 54) / 50);
      if (x > size.width || left <= 0) continue;
      final half = _loud(i, count) / 2 * (.35 + .65 * left);
      // Leans with the wave as it becomes a letter.
      final lean = half * .12 * (1 - left);
      canvas.drawLine(Offset(x - lean, y(x) - half), Offset(x + lean, y(x) + half), pen..strokeWidth = _bar * left);
    }
    for (final (letter, place) in letters) {
      final x = (place + shift) % length - 20;
      final grown = _smooth((x - middle + 10) / 52);
      if (x > size.width + 20 || grown <= 0) continue;
      canvas
        ..save()
        ..translate(x, y(x))
        ..rotate(atan(-_high * 2 * pi / _long * cos(_phase(x))))
        // Starts as thin and tall as a bar.
        ..scale(.12 + .88 * grown, 1.5 - .5 * grown);
      letter.paint(canvas, Offset(-letter.width / 2, -letter.height / 2));
      canvas.restore();
    }
    // Comes out of nothing at one edge and goes into nothing at the other.
    canvas
      ..drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const LinearGradient(
            colors: [Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
            stops: [.01, .14, .84, .99],
          ).createShader(area),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SpokenPainter old) => old.part != part || old.letters != letters;
}
