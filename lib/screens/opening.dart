import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import 'step.dart';

/// Plays once when the app opens: a voice wave runs across the screen, gathers into the logo,
/// and the logo flies to its place on the page. A touch goes straight to the flight.
class Opening extends StatefulWidget {
  const Opening({
    super.key,
    required this.ready,
    required this.page,
    required this.color,
    required this.ink,
    required this.child,
  });

  /// The first page is known and stands under the wave.
  final bool ready;

  /// A page the keyboard asked for. It opens at once, without the wave.
  final ValueNotifier<String?> page;

  /// Of the first page, and of the wave on it.
  final Color color;
  final Color ink;
  final Widget child;

  @override
  State<Opening> createState() => _OpeningState();
}

class _OpeningState extends State<Opening> with SingleTickerProviderStateMixin {
  static const _seconds = 3.3, _flight = 2.5;

  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_seconds * 1000).round()),
  );
  final _pageKey = GlobalKey();

  /// Where the page has its logo. Looked up when the flight starts.
  Rect? _target;
  bool _flying = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_watch);
    widget.page.addListener(_skipForPage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (still(context)) _done = true;
    _start();
  }

  @override
  void didUpdateWidget(Opening old) {
    super.didUpdateWidget(old);
    _start();
  }

  void _start() {
    if (widget.ready && !_done && !_controller.isAnimating) _controller.forward();
  }

  void _skipForPage() {
    if (widget.page.value != null && !_done) setState(_end);
  }

  void _end() {
    _done = true;
    _controller.stop();
  }

  void _watch() {
    if (_controller.isCompleted) return setState(_end);
    if (_flying || _controller.value * _seconds < _flight) return;
    setState(() {
      _flying = true;
      _target = _findLogo();
    });
  }

  Rect? _findLogo() {
    RenderBox? logo;
    void visit(Element element) {
      if (logo != null) return;
      if (element.widget is Logo) {
        logo = element.renderObject as RenderBox?;
      } else {
        element.visitChildren(visit);
      }
    }

    _pageKey.currentContext?.visitChildElements(visit);
    final found = logo;
    if (found == null || !found.hasSize) return null;
    return found.localToGlobal(Offset.zero, ancestor: context.findRenderObject()) & found.size;
  }

  @override
  void dispose() {
    widget.page.removeListener(_skipForPage);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      // The page waits, so its parts come in when the wave makes room for them.
      TickerMode(
        enabled: _done || _flying,
        child: KeyedSubtree(key: _pageKey, child: widget.child),
      ),
      if (!_done)
        GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!_flying) _controller.forward(from: _flight / _seconds);
          },
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: OpeningPainter(
                time: _controller.value * _seconds,
                page: widget.color,
                ink: widget.ink,
                target: _target,
              ),
            ),
          ),
        ),
    ],
  );
}

/// One moment of the opening. The logo's wave is a sine, so a voice can calm down into it.
class OpeningPainter extends CustomPainter {
  const OpeningPainter({required this.time, required this.page, required this.ink, this.target});
  final double time;
  final Color page;
  final Color ink;
  final Rect? target;

  static double _part(double t, double from, double to) => ((t - from) / (to - from)).clamp(0, 1);
  static double _smooth(double v) => (v < .5 ? 4 * v * v * v : 1 - pow(-2 * v + 2, 3) / 2).toDouble();
  static double _mix(double a, double b, double t) => a + (b - a) * t;

  /// How loud the voice is: syllables with small gaps.
  static double _loud(double t) => .34 + .66 * pow(sin(t * 5.1 + .3).abs(), .8) * (.65 + .35 * sin(t * 2.7 + .5));

  @override
  void paint(Canvas canvas, Size size) {
    // Android can ask for a first frame before the window has a size.
    if (size.isEmpty) return;

    final calm = _smooth(_part(time, 1.35, 2));
    final tail = _smooth(_part(time, 1.85, 2.35));
    final flight = _smooth(_part(time, 2.5, 3.1));
    // Only when the logo is past the page's black card, or it would be lost on it.
    final shown = _part(time, 2.96, 3.3);

    canvas.drawRect(Offset.zero & size, Paint()..color = page.withValues(alpha: 1 - shown));
    // The page's own logo stays hidden until this one has landed on it.
    if (target != null) canvas.drawRect(target!.inflate(3), Paint()..color = page);

    // Drawn in the logo's own measures, where its middle is (54, 54) and its width 71.
    final big = min(size.shortestSide, 440) / 150;
    final center = Offset(size.width / 2, size.height * .46);
    final at = Offset.lerp(center, target?.center ?? center, flight)!;
    final scale = _mix(big, target == null ? big : target!.width / 71, flight);

    final line = Paint()
      ..color = ink.withValues(alpha: target == null ? 1 - flight : 1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final across = size.width / big + 20;
    final width = _mix(across, 41.85, calm);
    final left = _mix(54, 44.125, calm) - width / 2;
    final turns = _mix(across / 40, 2.25, calm);
    final height = _mix(54, 45.75, calm);
    final phase = 5.2 * pow(max(0.0, 2 - time), 1.35);
    final voice = 2.3 * _loud(time) * Curves.easeOutCubic.transform(_part(time, .05, .45));
    final points = (width * 1.6).round().clamp(80, 600);
    final path = Path();
    for (var i = 0; i <= points; i++) {
      final u = i / points;
      final swell = pow(max(0.0, sin(pi * u)), .7) * (.72 + .28 * sin(u * 7 - time * 8));
      final y = height - 11.5 * _mix(voice * swell, 1, calm) * sin(2 * pi * turns * u - phase);
      i == 0 ? path.moveTo(left, y) : path.lineTo(left + width * u, y);
    }
    if (tail > 0) {
      const half = pi * 19.75;
      final drawn = tail * (half + 40.85);
      path.addArc(Rect.fromCircle(center: const Offset(65.05, 54), radius: 19.75), -pi / 2, min(drawn, half) / 19.75);
      if (drawn > half) path.lineTo(65.05 - (drawn - half), 73.75);
    }
    canvas
      ..translate(at.dx, at.dy)
      ..scale(scale)
      ..translate(-54, -54)
      ..drawPath(path, line);
  }

  @override
  bool shouldRepaint(OpeningPainter old) =>
      old.time != time || old.target != target || old.page != page || old.ink != ink;
}
