import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

const easeOut = Cubic(.23, 1, .32, 1);
const easeInOut = Cubic(.77, 0, .175, 1);

/// The phone asks for less motion. Nothing loops or travels then.
bool still(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Fades in and rises a little. [order] staggers the parts of one page.
class Appear extends StatefulWidget {
  const Appear({super.key, this.order = 0, required this.child});
  final int order;
  final Widget child;

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  late final int _wait = 70 * widget.order;
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 280 + _wait),
  )..forward();
  late final _shown = CurvedAnimation(
    parent: _controller,
    curve: Interval(_wait / (280 + _wait), 1, curve: easeOut),
  );

  @override
  void dispose() {
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rise = still(context) ? 0.0 : 14.0;
    return FadeTransition(
      opacity: _shown,
      child: AnimatedBuilder(
        animation: _shown,
        builder: (context, child) => Transform.translate(offset: Offset(0, rise * (1 - _shown.value)), child: child),
        child: widget.child,
      ),
    );
  }
}

/// Seconds running from 0 to [seconds], over and over. Stays at [rest] when motion is reduced.
class Loop extends StatefulWidget {
  const Loop({super.key, required this.seconds, this.rest = 0, required this.builder});
  final double seconds;
  final double rest;
  final Widget Function(BuildContext context, double time) builder;

  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.seconds * 1000).round()),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (still(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => still(context)
      ? widget.builder(context, widget.rest)
      : AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => widget.builder(context, _controller.value * widget.seconds),
        );
}

/// Becomes true after [delay]. Used to flip a drawn switch once the eye is on it.
class Later extends StatefulWidget {
  const Later({super.key, required this.delay, required this.builder});
  final Duration delay;
  final Widget Function(BuildContext context, bool now) builder;

  @override
  State<Later> createState() => _LaterState();
}

class _LaterState extends State<Later> {
  Timer? _timer;
  bool _now = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (still(context)) {
      _now = true;
    } else {
      _timer ??= Timer(widget.delay, () => setState(() => _now = true));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}

/// The voice as a flowing wave, as in the bubble.
class LineWave extends StatelessWidget {
  const LineWave({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Loop(
    seconds: 2 * pi,
    rest: 1,
    builder: (context, time) => CustomPaint(painter: _LinePainter(color, time)),
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.color, this.time);
  final Color color;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    // A pause now and then, when the line lies still.
    double loud(double t) => max(0, sin(t * 2) + .7) / 1.7 * (sin(t * 7) * .3 + .7);
    // Height, distance behind, strength and width. The strong line last, on top.
    for (final (tall, behind, strength, width) in const [
      (.4, 1.1, .24, 1.2),
      (.7, .55, .45, 1.4),
      (1.0, 0.0, 1.0, 2.3),
    ]) {
      final path = Path();
      for (var i = 0; i <= 60; i++) {
        final u = i / 60;
        // It starts in the middle and runs out to both ends.
        final swell = loud(time - (2 * u - 1).abs() * .25) * tall * pow(max(0.0, sin(pi * u)), 1.4);
        final y = size.height * (.5 - .5 * swell * sin(2 * pi * 2.2 * (u - .5) - time * 8 - behind));
        i == 0 ? path.moveTo(0, y) : path.lineTo(size.width * u, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: strength)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.time != time || old.color != color;
}

/// A row of dot columns that moves like a voice.
class DotWave extends StatelessWidget {
  const DotWave({super.key, required this.columns, required this.color, this.moving = true});
  final int columns;
  final Color color;
  final bool moving;

  @override
  Widget build(BuildContext context) => Loop(
    seconds: 2 * pi,
    rest: 1,
    builder: (context, time) => CustomPaint(painter: _WavePainter(columns, color, moving ? time : null)),
  );
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.columns, this.color, this.time);
  final int columns;
  final Color color;
  final double? time;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / columns;
    final paint = Paint()..color = color;
    final most = size.height / step / 2 - .5;
    for (var i = 0; i < columns; i++) {
      // Whole multiples of the time keep the loop seamless.
      final level = time == null
          ? 0.0
          : (sin(time! * 3 + i * .55) * .5 + .5) * (sin(time! * 2 - i * .31) * .4 + .6) * sin(pi * (i + .5) / columns);
      final dots = (level * most).round();
      for (var d = -dots; d <= dots; d++) {
        canvas.drawCircle(Offset(step * (i + .5), size.height / 2 + d * step), step * .3, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.time != time || old.color != color;
}
