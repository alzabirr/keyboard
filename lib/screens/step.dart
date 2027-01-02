import 'package:material_ui/material_ui.dart';

import '../guide.dart';
import '../icons.dart';
import '../motion.dart';
import '../style.dart';

/// A light button with a dark edge. The [quiet] one is white.
class SetupButton extends StatelessWidget {
  const SetupButton(this.text, {super.key, required this.onPressed, this.quiet = false});
  final String text;
  final VoidCallback? onPressed;
  final bool quiet;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(58),
      backgroundColor: quiet ? Colors.white : lilacSoft,
      foregroundColor: ink,
      disabledBackgroundColor: card,
      disabledForegroundColor: const Color(0xFF767676),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      side: BorderSide(color: onPressed == null ? const Color(0xFFBDBDBD) : ink, width: 2.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    onPressed: onPressed,
    child: Text(text, textAlign: TextAlign.center),
  );
}

/// How far setup is, in five pieces.
class SetupBars extends StatelessWidget {
  const SetupBars({super.key, required this.value, this.color = ink});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Setup',
    value: '${(value * 100).round()}%',
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: const Duration(milliseconds: 300),
      curve: easeOut,
      builder: (context, value, _) => Row(
        children: [
          for (var i = 0; i < 5; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: LinearProgressIndicator(
                  value: (value * 5 - i).clamp(0, 1),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                  color: color,
                  backgroundColor: line,
                  // The row above already says it.
                  semanticsLabel: null,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// The way through setup, a heading, what it is about, and the buttons. With a [pose] the guide stands above them.
class SetupFrame extends StatefulWidget {
  const SetupFrame({
    super.key,
    this.progress,
    this.onBack,
    this.onClose,
    required this.title,
    this.text,
    required this.children,
    required this.buttons,
    this.pose,
    this.spot,
  });

  /// Null outside of setup.
  final double? progress;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final String title;
  final String? text;
  final List<Widget> children;
  final List<Widget> buttons;
  final Pose? pose;

  /// Where the guide points first.
  final GlobalKey? spot;

  @override
  State<SetupFrame> createState() => _SetupFrameState();
}

class _SetupFrameState extends State<SetupFrame> {
  final _top = GlobalKey(), _base = GlobalKey();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final page = widget;
      final base = Column(
        key: _base,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: page.buttons,
      );
      // The buttons stay in sight, unless they would leave no room for the rest.
      final fixed = box.maxHeight > 330 + 100 * page.buttons.length * MediaQuery.textScalerOf(context).scale(1);
      final column = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (page.progress != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(21, 20, 21, 0),
              child: SetupBars(value: page.progress!, color: lilacDeep),
            ),
          if (page.onBack != null || page.onClose != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (page.onBack != null)
                    IconButton(
                      onPressed: page.onBack,
                      tooltip: 'Back',
                      icon: const SignIcon(Sign.back, color: ink),
                    )
                  else
                    const SizedBox(),
                  if (page.onClose != null) TextButton(onPressed: page.onClose, child: const Text('Close')),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, page.onBack == null ? 28 : 10, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    key: _top,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(page.title, style: heading.copyWith(fontSize: 32, height: 1.15)),
                      ),
                      if (page.text != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(page.text!, style: body.copyWith(fontSize: 17, height: 1.4)),
                        ),
                      const SizedBox(height: 26),
                      ...page.children,
                    ],
                  ),
                  if (!fixed) Padding(padding: const EdgeInsets.only(top: 12, bottom: 12), child: base),
                ],
              ),
            ),
          ),
          if (fixed) Padding(padding: const EdgeInsets.fromLTRB(24, 12, 24, 24), child: base),
        ],
      );
      if (page.pose == null) return column;
      return Stack(
        fit: StackFit.expand,
        children: [
          column,
          Guide(pose: page.pose!, top: _top, base: _base, button: _base, spot: page.spot),
        ],
      );
    },
  );
}

/// The bordered surface everything in setup sits on.
class SetupBox extends StatelessWidget {
  const SetupBox({
    super.key,
    required this.child,
    this.filled = false,
    this.faint = false,
    this.color,
    this.radius = 14,
    this.spot,
    this.onTap,
  });
  final Widget child;
  final bool filled;
  final bool faint;

  /// Instead of the colour that [filled] gives.
  final Color? color;
  final double radius;

  /// Put on the lower right edge, where the guide's finger goes.
  final GlobalKey? spot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      Material(
        color: color ?? (filled ? lilacSoft : Colors.white),
        animationDuration: const Duration(milliseconds: 180),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: faint ? const Color(0xFFBDBDBD) : ink, width: 2.5),
          borderRadius: BorderRadius.circular(radius),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
      if (spot != null) Positioned(key: spot, right: 14, bottom: 0, width: 44, height: 1, child: const SizedBox()),
    ],
  );
}

class Tick extends StatelessWidget {
  const Tick({super.key, required this.size, this.color = ink, this.mark = Colors.white});
  final double size;
  final Color color;
  final Color mark;

  @override
  Widget build(BuildContext context) => _Disc(size: size, color: color, icon: Sign.check, mark: mark);
}

class _Disc extends StatelessWidget {
  const _Disc({required this.size, required this.color, required this.icon, required this.mark});
  final double size;
  final Color color;
  final Sign icon;
  final Color mark;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: SignIcon(icon, size: size * .62, color: mark),
  );
}

/// The app's logo, the same line as its icon.
class Logo extends StatelessWidget {
  const Logo({super.key, required this.width, this.color = ink});
  final double width;
  final Color color;

  static final line =
      drawing(
          'M23.2 45.75C24.717 39.859 26.167 34.25 27.85 34.25C29.533 34.25 30.983 39.859 32.5 45.75'
          'C34.017 51.641 35.467 57.25 37.15 57.25C38.833 57.25 40.283 51.641 41.8 45.75'
          'C43.317 39.859 44.767 34.25 46.45 34.25C48.133 34.25 49.583 39.859 51.1 45.75'
          'C52.617 51.641 54.067 57.25 55.75 57.25C57.433 57.25 58.883 51.641 60.4 45.75'
          'C61.917 39.859 63.367 34.25 65.05 34.25',
        )
        ..arcToPoint(const Offset(65.05, 73.75), radius: const Radius.circular(19.75))
        ..lineTo(24.2, 73.75);

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(width, width * 50 / 71), painter: _LogoPainter(color));
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 71)
      ..translate(-18.5, -29)
      ..drawPath(
        Logo.line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color;
}
