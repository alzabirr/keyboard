import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../guide.dart';
import '../icons.dart';
import '../motion.dart';
import '../style.dart';
import 'step.dart';

/// The last page of setup.
class ReadyPage extends StatelessWidget {
  const ReadyPage({super.key, required this.ready, required this.onFinish});

  /// Nothing that talking needs is turned off.
  final bool ready;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(),
              Column(
                children: [
                  SizedBox(
                    height: (box.maxHeight - 300).clamp(220, _Portrait.size.height),
                    child: FittedBox(child: _Portrait(ready: ready)),
                  ),
                  const SizedBox(height: 32),
                  Semantics(
                    header: true,
                    child: Text(
                      ready ? 'You’re all set' : 'Almost there',
                      textAlign: TextAlign.center,
                      style: heading.copyWith(fontSize: 42, height: 1.15, letterSpacing: -1.2),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ready
                        ? 'Tap a text field in any app and talk.'
                        : 'Something is still turned off. You can turn it on from Home at any time.',
                    textAlign: TextAlign.center,
                    style: body.copyWith(fontSize: 18, height: 1.4),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: SetupButton('Finish', onPressed: onFinish),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The guide in a circle that only her head and hands leave, with a check mark when all is done.
class _Portrait extends StatefulWidget {
  const _Portrait({required this.ready});
  final bool ready;

  static const size = Size(330, 350);
  static final circle = Rect.fromCircle(center: const Offset(165, 190), radius: 150);

  @override
  State<_Portrait> createState() => _PortraitState();
}

class _PortraitState extends State<_Portrait> {
  final _top = GlobalKey(), _base = GlobalKey();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.fromSize(
      size: _Portrait.size,
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: _Portrait.circle,
            child: const DecoratedBox(
              decoration: BoxDecoration(color: lilacSoft, shape: BoxShape.circle),
            ),
          ),
          Positioned(key: _top, left: 0, right: 0, top: 0, height: 20, child: const SizedBox()),
          Positioned(key: _base, left: 0, right: 0, top: _Portrait.circle.bottom, height: 1, child: const SizedBox()),
          Positioned.fill(
            child: ClipPath(
              clipper: const _InCircle(),
              child: Guide(
                pose: widget.ready ? Pose.cheer : Pose.hear,
                top: _top,
                base: _base,
                button: _base,
                talks: widget.ready,
              ),
            ),
          ),
          if (widget.ready)
            Positioned(
              right: 28,
              bottom: 6,
              // Comes once she is there.
              child: TweenAnimationBuilder(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: still(context) ? Duration.zero : const Duration(milliseconds: 1100),
                curve: const Interval(.55, 1, curve: Curves.easeOutBack),
                builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: Disc(Sign.check, size: 66, color: ink, mark: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Everything above the middle of the circle, and below it only what is inside.
class _InCircle extends CustomClipper<Path> {
  const _InCircle();

  @override
  Path getClip(Size size) => Path()
    ..addRect(Rect.fromLTRB(0, 0, size.width, _Portrait.circle.center.dy))
    ..addArc(_Portrait.circle, 0, pi);

  @override
  bool shouldReclip(_InCircle old) => false;
}
