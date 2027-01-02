import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../style.dart';
import 'step.dart';

/// The page of setup that says what the app does, above a big logo that is drawn in one line.
class VoicePage extends StatelessWidget {
  const VoicePage({super.key, required this.onPressed});
  final VoidCallback onPressed;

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
              Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: 440, minHeight: min(box.maxHeight * .66, 620)),
                  padding: const EdgeInsets.only(top: 32, bottom: 47),
                  decoration: BoxDecoration(color: const Color(0xFFDAD0F8), borderRadius: BorderRadius.circular(28)),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(26, 0, 24, 24),
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Wave Text turns your voice into text in every app',
                            style: heading.copyWith(fontSize: 33, letterSpacing: -.7),
                          ),
                        ),
                      ),
                      ExcludeSemantics(
                        child: AspectRatio(
                          aspectRatio: _BigLogo.size.aspectRatio,
                          child: RepaintBoundary(
                            child: TweenAnimationBuilder(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: still(context) ? Duration.zero : const Duration(milliseconds: 2400),
                              // Waits until the page before has faded out.
                              curve: const Interval(.2, 1, curve: Curves.easeInOut),
                              builder: (context, drawn, _) => CustomPaint(painter: _BigLogo(drawn)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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

/// The logo's line from the start of its wave to beyond the card's left edge.
class _BigLogo extends CustomPainter {
  const _BigLogo(this.drawn);
  final double drawn;

  static const size = Size(342, 192);
  static final _line = (Path.from(Logo.line)..lineTo(-10, 73.75)).computeMetrics().first;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawn <= 0) return;
    canvas
      ..scale(size.width / _BigLogo.size.width)
      ..translate(-44, -125.5)
      ..scale(4.1)
      ..drawPath(
        _line.extractPath(0, _line.length * drawn),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_BigLogo old) => old.drawn != drawn;
}
