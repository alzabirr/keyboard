import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'style.dart';

/// How the guide stands on a page.
enum Pose {
  /// Leans in from the right edge.
  right,

  /// Leans in from the left edge.
  left,

  /// Comes up from below.
  rise,

  /// Comes up with a finger on her lips.
  hush,

  /// Comes up with a hand behind her ear.
  hear,

  /// Comes up with both hands in the air.
  cheer,
}

/// The person who leads through setup. She fills the free space between [top] and [base], points at [spot]
/// first and at the button afterwards (only at [spot] when she [tells]), and stays away when there is no room for her.
class Guide extends StatefulWidget {
  const Guide({
    super.key,
    required this.pose,
    required this.top,
    required this.base,
    required this.button,
    this.spot,
    this.overlap = 0,
    this.beside = 0,
    this.talks = false,
    this.tells = false,
  });
  final Pose pose;

  /// She stays below the end of this one, except for [overlap].
  final GlobalKey top;
  final double overlap;

  /// The width of what she stands next to while she overlaps. She becomes smaller to leave it free.
  final double beside;

  /// She stands on the upper edge of this one.
  final GlobalKey base;
  final GlobalKey button;
  final GlobalKey? spot;
  final bool talks;

  /// Her voice is drawn as a wave that turns into the words below her.
  final bool tells;

  @override
  State<Guide> createState() => _GuideState();
}

class _GuideState extends State<Guide> with SingleTickerProviderStateMixin {
  final _time = ValueNotifier(0.0);
  final _self = GlobalKey();
  final _hand = _Hand();
  late final Ticker _ticker = createTicker((elapsed) => _time.value = elapsed.inMicroseconds / 1e6);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (still(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          key: _self,
          size: Size.infinite,
          painter: _GuidePainter(widget, _self, _hand, still(context) ? null : _time),
        ),
      ),
    ),
  );
}

/// Where the pointing hand is now. It glides after its goal, so a new goal never makes it jump.
class _Hand {
  Offset? at;
  double angle = 0;
  double time = 0;

  void follow(Offset goal, double goalAngle, double? now) {
    final near = now == null || at == null ? 1.0 : 1 - exp(-(now - time).clamp(0, .1) * 9);
    at = at == null ? goal : Offset.lerp(at, goal, near)!;
    angle += (goalAngle - angle) * near;
    time = now ?? 0;
  }
}

const _skin = Colors.white;
const _sleeve = 46.0;

class _GuidePainter extends CustomPainter {
  _GuidePainter(this.guide, this.self, this.hand, this.clock) : super(repaint: clock);
  final Guide guide;
  final GlobalKey self;
  final _Hand hand;
  final ValueNotifier<double>? clock;

  Rect? _rect(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject() as RenderBox?;
    final own = self.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || own == null || !box.hasSize) return null;
    // Both live in the same page, whatever moves that page as a whole.
    return MatrixUtils.transformRect(
      Matrix4.inverted(own.getTransformTo(null))..multiply(box.getTransformTo(null)),
      Offset.zero & box.size,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final top = _rect(guide.top)?.bottom, base = _rect(guide.base)?.top, button = _rect(guide.button);
    if (top == null || base == null || button == null) return;
    final pose = size.width > 560 && guide.pose.index < 2 ? Pose.rise : guide.pose;
    final leans = pose.index < 2;
    final unit = min(size.width / 390, 1.25);
    final room = (base - top + guide.overlap) / unit;
    final free = guide.overlap > 0 ? (size.width - guide.beside) / 236 : unit;
    final k = min(free, unit * min(1.0, room / (leans ? 414 : 372)));
    if (k < unit * .48) return;

    final now = clock?.value;
    final t = now ?? 1.4;
    final come = const Cubic(.2, 1.25, .4, 1).transform(((t - .12) / .62).clamp(0, 1));
    final breath = now == null ? 0.0 : sin(t * 2.4) * 1.6;

    // Her own coordinates: leaning, the edge is at 400 and the ground at 634. Rising, her face is at 0, 0.
    final flip = pose == Pose.left ? -1.0 : 1.0;
    final ground = leans ? 634.0 : 272.0;
    final origin = leans ? Offset(pose == Pose.left ? 0 : size.width, base) : Offset(size.width * .47, base);
    final anchor = leans ? const Offset(400, 634) : Offset(0, ground);
    Offset local(Offset p) => Offset((p.dx - origin.dx) / k * flip, (p.dy - origin.dy) / k) + anchor;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (guide.tells && leans) _voice(canvas, origin, anchor, k, t, now == null);
    if (pose == Pose.cheer) _sparkle(canvas, Rect.fromLTRB(0, top, size.width, base), unit, t);

    canvas
      ..translate(origin.dx, origin.dy)
      ..scale(k * flip, k)
      ..translate(-anchor.dx, -anchor.dy);
    final body = leans ? Offset((1 - come) * 330, breath) : Offset(0, (1 - come) * 380 + breath);

    // The body never shows below the ground. The pointing arm may, once she has arrived.
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(-2000, -2000, 2000, ground - 3));
    canvas.translate(body.dx, body.dy);
    leans ? _leaning(canvas, t) : _rising(canvas, pose, ground, t);
    canvas.restore();

    if (pose != Pose.hear && pose != Pose.cheer) {
      final spot = _rect(guide.spot);
      final press = now == null ? 0.0 : max(0.0, sin((t - 1.2) * 3.6)) * 7;
      final Offset goal;
      final double angle;
      if (t < .6) {
        goal = leans ? const Offset(176, 560) : const Offset(120, 190);
        angle = leans ? 190 : 20;
      } else if (pose == Pose.hush && t < 4.2) {
        goal = const Offset(-7, 40);
        angle = -4;
      } else if (spot != null && (t < 4.2 || now == null || guide.tells)) {
        // Next to the arrow, which moves with her size.
        goal = guide.tells ? Offset(182, local(spot.topCenter).dy - 6) : local(spot.bottomCenter + const Offset(0, 5));
        angle = guide.tells ? 191 : (leans ? -5 : 6);
      } else {
        goal = local(button.topLeft + Offset(button.width * (pose == Pose.right ? .16 : .84), 14));
        angle = leans ? 190 : 170;
      }
      hand.follow(goal, angle, now);
      final way = Offset(sin(hand.angle * pi / 180), -cos(hand.angle * pi / 180));
      if (t < .75) canvas.clipRect(Rect.fromLTRB(-2000, -2000, 2000, ground - 3));
      canvas.translate(body.dx, 0);
      _pointing(canvas, leans, hand.at! - way * press, hand.angle, way, hush: pose == Pose.hush && t < 4.2);
    }
    canvas.restore();
  }

  void _leaning(Canvas canvas, double t) {
    _fill(canvas, 'M480 396H400C340 372 262 376 236 432C222 500 270 610 400 634H480Z', lilac);
    _open(canvas, _rest, const Offset(356, 338), 16 + 5 * sin(t * 2));
    _line(canvas, 'M330 420C400 440 384 392 362 356', _sleeve, lilac);
    _line(canvas, 'M250 494C262 540 300 580 340 600M306 440C316 452 330 458 344 456', 5.5);
    _head(canvas, const Offset(226, 316), -10, t, guide.talks, false);
  }

  void _rising(Canvas canvas, Pose pose, double ground, double t) {
    _fill(canvas, 'M-98 700V272C-110 190-100 100-58 92C-30 84 30 84 58 92C100 100 110 190 98 272V700Z', lilac);
    _line(canvas, 'M-60 150C-64 180-64 215-60 262M60 150C64 180 64 215 60 262', 5.5);
    void resting(double side) {
      canvas.save();
      canvas.scale(side, 1);
      _open(canvas, _rest, Offset(-46, ground - 18), 78);
      _line(canvas, 'M-58 118C-116 190-112 ${ground - 18}-66 ${ground - 18}', _sleeve, lilac);
      canvas.restore();
    }

    switch (pose) {
      case Pose.cheer:
        for (final side in const [-1.0, 1.0]) {
          canvas.save();
          canvas.scale(side, 1);
          _open(canvas, _wave, const Offset(133, 8), 14 + 9 * sin(t * 5));
          _line(canvas, 'M57 120C145 168 151 108 127 32', 44, lilac);
          canvas.restore();
        }
      case Pose.hear:
        _open(canvas, _wave, const Offset(-88, 42), 16 + 3 * sin(t * 2.2));
        _line(canvas, 'M-59 120C-159 192-145 112-96 66', _sleeve, lilac);
        resting(-1);
      default:
        resting(1);
    }
    _head(canvas, Offset.zero, pose == Pose.hear ? -6 : 3, t, guide.talks, pose == Pose.rise);
  }

  void _pointing(Canvas canvas, bool leans, Offset tip, double angle, Offset way, {required bool hush}) {
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(angle * pi / 180);
    canvas.translate(9, 52);
    _joined(canvas, const [('M0 8V-12', 24.0), ('M-8-14L-9-48', 8.0)]);
    _line(canvas, 'M3-22V-13M11-18V-11', 4);
    canvas.restore();
    final from = leans ? const Offset(268, 442) : const Offset(56, 116);
    final side = Offset(-way.dy, way.dx);
    final end = tip - way * 74 + side * 7;
    final bend = min(58.0, (end - from).distance * .4);
    final out = from + (hush ? const Offset(44, 96) : (leans ? const Offset(-64, 32) : const Offset(58, 20)));
    final low = end - way * bend;
    canvas.drawPath(
      Path()
        ..moveTo(from.dx, from.dy)
        ..cubicTo(out.dx, out.dy, low.dx, low.dy, end.dx, end.dy),
      _pen(_sleeve, lilac),
    );
  }

  /// The wave from her mouth, and the arrow to what it becomes.
  void _voice(Canvas canvas, Offset origin, Offset anchor, double k, double t, bool all) {
    canvas
      ..save()
      ..translate(origin.dx, origin.dy)
      ..scale(k)
      ..translate(-anchor.dx, -anchor.dy);
    const heights = [7, 14, 24, 12, 30, 18, 26, 10, 16, 7];
    final shown = all ? 1.0 : ((t - .8) / .5).clamp(0.0, 1.0);
    for (final (i, high) in heights.indexed) {
      final h = high * shown * (all ? 1 : .45 + .55 * sin(t * 6 - i * .9).abs());
      if (h > 0) canvas.drawLine(Offset(40.0 + i * 14, 346 - h), Offset(40.0 + i * 14, 346 + h), _pen(6, lilacDeep));
    }
    final drawn = all ? 1.0 : easeInOut.transform(((t - 1.1) / .6).clamp(0, 1));
    if (drawn > 0) {
      final line = _path('M62 394C40 460 50 550 82 616').computeMetrics().first;
      canvas.drawPath(line.extractPath(0, line.length * drawn), _pen(6, ink));
      if (drawn == 1) _line(canvas, 'M62 604L82 616L90 594', 6);
    }
    canvas.restore();
  }

  void _sparkle(Canvas canvas, Rect area, double unit, double t) {
    const marks = [
      (.12, .16, 0),
      (.27, .05, 1),
      (.42, .03, 2),
      (.62, .05, 3),
      (.8, .03, 1),
      (.9, .12, 0),
      (.92, .3, 2),
    ];
    final shown = easeOut.transform(((t - .5) / .5).clamp(0, 1));
    for (final (i, (x, y, kind)) in marks.indexed) {
      canvas
        ..save()
        ..translate(area.left + area.width * x, area.top + area.height * y + 14 * unit + 4 * sin(t * 2 + i))
        ..scale(unit * shown)
        ..rotate(.2 * sin(t * 1.5 + i));
      switch (kind) {
        case 0:
          _line(canvas, 'M0-11V11M-11 0H11', 5, lilacDeep);
        case 1:
          _line(canvas, 'M-6-6L6 6M6-6L-6 6', 5);
        case 2:
          canvas.drawCircle(Offset.zero, 6, Paint()..color = lilac);
        default:
          canvas.drawCircle(Offset.zero, 7, Paint()..color = lilacDeep);
      }
      canvas.restore();
    }
  }

  void _head(Canvas canvas, Offset at, double tilt, double t, bool talks, bool flip) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..translate(10, 80)
      ..rotate((clock == null ? 0 : sin(t * 1.7) * 2) * pi / 180)
      ..translate(-10, -80)
      ..rotate(tilt * pi / 180)
      ..scale(flip ? -.96 : .96, .96);
    _fill(canvas, 'M-54 40C-70-30-56-92 4-94C66-94 76-30 62 44C44 58 30 52 26 40L-30 44C-38 54-48 50-54 40Z', ink);
    for (final part in const [
      'M0 40L-2 86C8 98 26 96 34 84L30 26',
      'M-40-28C-44 8-40 38-14 52C10 62 34 38 38 6L42-34C30-64-30-64-40-28Z',
    ]) {
      _fill(canvas, part, _skin);
      _line(canvas, part, 6.5);
    }
    final open = clock != null && t % 3.1 > 2.96 ? 2.5 : 11.0;
    for (final eye in const [Offset(-22, -3), Offset(14, -5)]) {
      canvas.drawOval(Rect.fromCenter(center: eye, width: 8.4, height: open), Paint()..color = ink);
    }
    _line(canvas, 'M-31-18C-27-23-21-23-16-20M6-22C12-26 18-25 23-21', 6);
    _line(canvas, 'M-6-8C-9 2-16 12-14 15C-12 19-7 18-4 17', 5.5);
    if (talks) {
      canvas
        ..save()
        ..translate(-10, 30)
        ..scale(1, clock == null ? 1 : .4 + .6 * (sin(t * 8) * cos(t * 3.3)).abs());
      _fill(canvas, 'M-15-5C-6-2 6-3 14-7C14 14-12 18-15-5Z', ink);
      _line(canvas, 'M-15-5C-6-2 6-3 14-7C14 14-12 18-15-5Z', 4);
      canvas.restore();
    } else {
      _line(canvas, 'M-24 28C-16 37-2 36 6 26', 5.5);
    }
    _fill(canvas, 'M-43-14C-46-62-20-84 6-82C40-80 52-50 46-10C36-24 30-36 28-50C10-36-24-30-43-14Z', ink);
    _line(canvas, 'M-14-72C0-80 20-78 32-66', 3.5, Colors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GuidePainter old) => true;
}

const _wave = [
  ('M0 8V-14', 22.0),
  ('M-8-18L-18-42', 7.0),
  ('M-1-22L-3-50', 7.0),
  ('M7-20L13-46', 7.0),
  ('M10-8L28-22', 8.0),
];
const _rest = [('M0 8V-12', 22.0), ('M-8-16L-9-34', 7.0), ('M1-18V-38', 7.0), ('M9-14L11-30', 7.0)];

void _open(Canvas canvas, List<(String, double)> fingers, Offset wrist, double angle) {
  canvas
    ..save()
    ..translate(wrist.dx, wrist.dy)
    ..rotate(angle * pi / 180);
  _joined(canvas, fingers);
  canvas.restore();
}

/// Every part in black first and in white on top, so the parts share one outline.
void _joined(Canvas canvas, List<(String, double)> parts) {
  for (final (part, width) in parts) {
    _line(canvas, part, width + 12);
  }
  for (final (part, width) in parts) {
    _line(canvas, part, width, _skin);
  }
}

Paint _pen(double width, Color color) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _line(Canvas canvas, String path, double width, [Color color = ink]) =>
    canvas.drawPath(_path(path), _pen(width, color));

void _fill(Canvas canvas, String path, Color color) => canvas.drawPath(_path(path), Paint()..color = color);

final _paths = <String, Path>{};
Path _path(String data) => _paths[data] ??= drawing(data);

/// Reads the few SVG path commands the drawings here use: M, L, H, V, C, S and Z, and their relative forms.
Path drawing(String data) {
  final path = Path();
  final parts = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)').allMatches(data).map((m) => m[0]!).toList();
  var i = 0;
  var command = '';
  var at = Offset.zero, start = Offset.zero, handle = Offset.zero;
  double number() => double.parse(parts[i++]);
  while (i < parts.length) {
    if (RegExp('[a-zA-Z]').hasMatch(parts[i])) command = parts[i++];
    final from = command == command.toLowerCase() ? at : Offset.zero;
    Offset point() => from + Offset(number(), number());
    switch (command.toUpperCase()) {
      case 'M':
        at = start = handle = point();
        path.moveTo(at.dx, at.dy);
        command = command == 'm' ? 'l' : 'L';
      case 'L':
        at = handle = point();
        path.lineTo(at.dx, at.dy);
      case 'H':
        at = handle = Offset(from.dx + number(), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V':
        at = handle = Offset(at.dx, from.dy + number());
        path.lineTo(at.dx, at.dy);
      case 'C' || 'S':
        final first = command.toUpperCase() == 'C' ? point() : at * 2 - handle;
        final second = handle = point();
        at = point();
        path.cubicTo(first.dx, first.dy, second.dx, second.dy, at.dx, at.dy);
      case 'Z':
        path.close();
        at = handle = start;
      default:
        throw FormatException('Unknown path command', command);
    }
  }
  return path;
}
