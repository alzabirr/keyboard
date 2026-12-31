import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../style.dart';

/// Three things worth knowing, turning by themselves until the first touch.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  static const _pages = [
    ('Talk instead of typing', _Arc()),
    ('Speak Bengali or English', _Pills()),
    ('Works without internet', _Offline()),
  ];

  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (still(context)) {
      _timer?.cancel();
    } else {
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 3600),
        (_) => _controller.animateToPage(
          (_page + 1) % _pages.length,
          duration: const Duration(milliseconds: 500),
          curve: easeInOut,
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
    child: Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Listener(
                onPointerDown: (_) => _timer?.cancel(),
                child: PageView(
                  controller: _controller,
                  onPageChanged: (page) => setState(() => _page = page),
                  children: [
                    for (final (heading, art) in _pages)
                      LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: box.maxHeight),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                                  child: Semantics(
                                    header: true,
                                    child: Text(
                                      heading,
                                      textAlign: TextAlign.center,
                                      style: title.copyWith(fontSize: 38, color: Colors.white),
                                    ),
                                  ),
                                ),
                                ExcludeSemantics(
                                  child: MediaQuery.withNoTextScaling(
                                    child: SizedBox(height: 260, width: double.infinity, child: art),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.all(4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _page ? Colors.white : const Color(0xFF5F5F5F),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: ink),
                onPressed: widget.onStart,
                child: const Text('Get started'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Spoken words travelling along an arc into the microphone below it.
class _Arc extends StatelessWidget {
  const _Arc();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Positioned.fill(
        child: Loop(seconds: 24, builder: (context, time) => CustomPaint(painter: _ArcPainter(time / 24))),
      ),
      Container(
        width: 168,
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: ink,
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: BorderRadius.circular(32),
        ),
        child: const DotWave(columns: 17, color: Colors.white),
      ),
    ],
  );
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.shift);
  final double shift;

  static final _words = [
    for (final word
        in 'See you tomorrow at three. কাল বিকেল তিনটায় দেখা হবে। I am on my way home. একটু পরে ফোন দিচ্ছি।'.split(
          ' ',
        ))
      TextPainter(
        text: TextSpan(
          text: word,
          style: const TextStyle(fontSize: 19, height: 1.4, color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
  ];
  static const _gap = 8.0;
  static final _length = _words.fold(0.0, (sum, word) => sum + word.width + _gap);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final radius = size.width * .72;
    final centre = Offset(size.width / 2, 28 + radius);
    final half = size.width * .62;
    for (var start = -half - shift * _length; start < half; start += _length) {
      var along = start;
      for (final word in _words) {
        final middle = along + word.width / 2;
        if (middle > -half && middle < half) {
          canvas
            ..save()
            ..translate(centre.dx, centre.dy)
            ..rotate(middle / radius)
            ..translate(-word.width / 2, -radius);
          word.paint(canvas, Offset(0, -word.height / 2));
          canvas.restore();
        }
        along += word.width + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.shift != shift;
}

/// The languages take turns.
class _Pills extends StatelessWidget {
  const _Pills();

  @override
  Widget build(BuildContext context) => Loop(
    seconds: 3.2,
    builder: (context, time) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (i, name, said) in const [
          (0, 'বাংলা', 'কাল বিকেল তিনটায় দেখা হবে।'),
          (1, 'English', 'See you tomorrow at three.'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 400),
              curve: easeInOut,
              scale: (time < 1.6) == (i == 0) ? 1 : .94,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 272,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
                  color: (time < 1.6) == (i == 0) ? Colors.white : const Color(0xFF2B2B2B),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 400),
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: (time < 1.6) == (i == 0) ? ink : const Color(0xFFBDBDBD),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
                      Text(said),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Rings of dots that breathe but never leave the circle.
class _Offline extends StatelessWidget {
  const _Offline();

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: 250,
      child: Loop(
        seconds: 2 * pi,
        rest: 1,
        builder: (context, time) => CustomPaint(
          painter: _FieldPainter(time),
          child: Center(
            child: Container(
              width: 92,
              height: 92,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.airplanemode_active, size: 40, color: ink),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FieldPainter extends CustomPainter {
  const _FieldPainter(this.time);
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 260;
    for (var ring = 0; ring < 6; ring++) {
      final glow = sin(time * 2 - ring * .8) * .5 + .5;
      final paint = Paint()..color = Colors.white.withValues(alpha: .3 + .7 * glow);
      for (var i = 0; i < 36; i++) {
        final at = Offset.fromDirection(2 * pi * i / 36, (62 + ring * 12) * unit);
        canvas.drawCircle(size.center(at), (1.3 + 1.4 * glow) * unit, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_FieldPainter old) => old.time != time;
}
