import 'package:material_ui/material_ui.dart';

import '../guide.dart';
import '../motion.dart';
import '../style.dart';

/// One page of setup: heading, explanation, something to look at, the guide and the button.
class StepPage extends StatefulWidget {
  const StepPage({
    super.key,
    required this.heading,
    required this.text,
    required this.pose,
    this.art,
    this.spot,
    this.overlap = 0,
    this.beside = 0,
    this.talks = false,
    this.tells = false,
    this.footer,
    required this.button,
    required this.onPressed,
    this.onSkip,
  });
  final String heading;
  final String text;
  final Pose pose;

  /// Gets one key for each place the guide may point at. [spot] says at which one she does.
  final Widget Function(List<GlobalKey> spots)? art;
  final int? spot;

  /// How far the guide may stand beside the picture instead of below it.
  final double overlap;
  final double beside;
  final bool talks;
  final bool tells;

  /// Stands right above the button. Counts as the last spot.
  final Widget? footer;
  final String button;
  final VoidCallback? onPressed;
  final VoidCallback? onSkip;

  @override
  State<StepPage> createState() => _StepPageState();
}

class _StepPageState extends State<StepPage> {
  final _top = GlobalKey(), _base = GlobalKey(), _button = GlobalKey();
  final _spots = [GlobalKey(), GlobalKey()];

  @override
  Widget build(BuildContext context) {
    final page = widget;
    // Beside the picture there is only room while the picture has its normal size.
    final roomy = MediaQuery.textScalerOf(context).scale(16) < 20 && MediaQuery.sizeOf(context).width >= 350;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      key: _top,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Appear(
                          child: Semantics(header: true, child: Text(page.heading, style: heading)),
                        ),
                        const SizedBox(height: 8),
                        Appear(
                          order: 1,
                          child: Semantics(liveRegion: true, child: Text(page.text, style: body)),
                        ),
                        if (page.art != null) ...[
                          const SizedBox(height: 20),
                          Appear(
                            order: 2,
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 440),
                                child: page.art!(_spots),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Column(
                        key: _base,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (page.footer != null) ...[
                            KeyedSubtree(key: _spots.last, child: page.footer!),
                            const SizedBox(height: 20),
                          ],
                          SetupButton(key: _button, page.button, onPressed: page.onPressed),
                          if (page.onSkip != null) ...[
                            const SizedBox(height: 12),
                            SetupButton('Not now', onPressed: page.onSkip, quiet: true),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: Guide(
                  // On the other side she arrives anew.
                  key: ValueKey(page.pose),
                  pose: page.pose,
                  top: _top,
                  base: _base,
                  button: _button,
                  spot: page.spot == null ? null : _spots[page.spot!],
                  overlap: roomy ? page.overlap : 0,
                  beside: page.beside,
                  talks: page.talks,
                  tells: page.tells,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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

/// The bordered surface everything in setup sits on.
class SetupBox extends StatelessWidget {
  const SetupBox({
    super.key,
    required this.child,
    this.filled = false,
    this.faint = false,
    this.radius = 14,
    this.spot,
    this.onTap,
  });
  final Widget child;
  final bool filled;
  final bool faint;
  final double radius;

  /// Put on the lower right edge, where the guide's finger goes.
  final GlobalKey? spot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      Material(
        color: filled ? lilacSoft : Colors.white,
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

/// One of several to choose from.
class Choice extends StatelessWidget {
  const Choice({super.key, required this.name, required this.chosen, this.spot, this.onTap});
  final String name;
  final bool chosen;
  final GlobalKey? spot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      button: onTap != null,
      selected: chosen,
      child: SetupBox(
        filled: chosen,
        faint: !chosen,
        spot: spot,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Expanded(child: Text(name, style: strong)),
              const SizedBox(width: 12),
              chosen ? const Tick(size: 28) : const Icon(Icons.radio_button_off, size: 28, color: Color(0xFF8A8A8A)),
            ],
          ),
        ),
      ),
    ),
  );
}

const heading = TextStyle(fontSize: 27, height: 1.2, letterSpacing: -.5, fontWeight: FontWeight.w700, color: ink);
const strong = TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600, color: ink);

class Tick extends StatelessWidget {
  const Tick({super.key, required this.size, this.color = ink, this.mark = Colors.white});
  final double size;
  final Color color;
  final Color mark;

  @override
  Widget build(BuildContext context) => _Disc(size: size, color: color, icon: Icons.check_rounded, mark: mark);
}

class Mic extends StatelessWidget {
  const Mic({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => _Disc(size: size, color: ink, icon: Icons.mic_none, mark: Colors.white);
}

class _Disc extends StatelessWidget {
  const _Disc({required this.size, required this.color, required this.icon, required this.mark});
  final double size;
  final Color color;
  final IconData icon;
  final Color mark;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, size: size * .62, color: mark),
  );
}

/// A sentence of which [said] words are written. The others keep their place, so nothing jumps.
class Written extends StatelessWidget {
  const Written(this.words, {super.key, required this.said, required this.style});
  final String words;
  final int said;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final all = words.split(' ');
    final now = said.clamp(0, all.length);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: all.take(now).join(' ')),
          const TextSpan(
            text: '|',
            style: TextStyle(fontWeight: FontWeight.w300),
          ),
          TextSpan(
            text: now == all.length ? '' : ' ${all.skip(now).join(' ')}',
            style: const TextStyle(color: Colors.transparent),
          ),
        ],
      ),
      style: style,
    );
  }
}

/// The app's logo, the same line as its icon.
class Logo extends StatelessWidget {
  const Logo({super.key, required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(width, width * 50 / 71), painter: const _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  static final _line =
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
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 71)
      ..translate(-18.5, -29)
      ..drawPath(
        _line,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
