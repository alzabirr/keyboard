import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'motion.dart';

const ink = Color(0xFF111111);
const muted = Color(0xFF5F5F5F);
const card = Color(0xFFF7F7F7);
const line = Color(0xFFDEDEDE);

/// Quiet text on black.
const pale = Color(0xFFCFCFCF);

/// Only setup has colour. The app itself stays black and white.
const lilac = Color(0xFFCFC5F3);
const lilacDeep = Color(0xFF5A4A9C);
const lilacSoft = Color(0xFFECE7FB);

const heading = TextStyle(fontSize: 27, height: 1.2, letterSpacing: -.5, fontWeight: FontWeight.w700, color: ink);
const strong = TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600, color: ink);
const body = TextStyle(fontSize: 16, height: 1.5, color: muted);

/// The colours of the app's own pages, light and dark. Setup is always light.
class Shade extends ThemeExtension<Shade> {
  const Shade({
    required this.page,
    required this.ink,
    required this.muted,
    required this.soft,
    required this.line,
    required this.card,
    required this.raised,
    required this.mark,
    required this.faint,
    required this.edge,
  });
  final Color page;

  /// Text, and small surfaces that stand out.
  final Color ink;
  final Color muted;

  /// Groups of rows.
  final Color soft;
  final Color line;

  /// The big surface with white text on it.
  final Color card;

  /// A round button on [soft].
  final Color raised;

  /// What stands on [ink].
  final Color mark;
  final Color faint;

  /// Around the bar at the bottom.
  final Color edge;

  static const light = Shade(
    page: Colors.white,
    ink: Color(0xFF111111),
    muted: Color(0xFF5F5F5F),
    soft: Color(0xFFF3F3F3),
    line: Color(0xFFDEDEDE),
    card: Color(0xFF111111),
    raised: Colors.white,
    mark: Colors.white,
    faint: Color(0xFFB4B4B4),
    edge: Color(0xFF111111),
  );

  static const dark = Shade(
    page: Colors.black,
    ink: Color(0xFFF2F2F2),
    muted: Color(0xFFA6A6A6),
    soft: Color(0xFF121212),
    line: Color(0xFF2A2A2A),
    card: Color(0xFF1C1C1C),
    raised: Color(0xFF2A2A2A),
    mark: Colors.black,
    faint: Color(0xFF555555),
    edge: Color(0xFF3D3D3D),
  );

  TextStyle get heading => _heading.copyWith(color: ink);
  TextStyle get strong => _strong.copyWith(color: ink);
  TextStyle get body => _body.copyWith(color: muted);

  @override
  Shade copyWith() => this;

  @override
  Shade lerp(Shade? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return Shade(
      page: mix(page, other.page),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      soft: mix(soft, other.soft),
      line: mix(line, other.line),
      card: mix(card, other.card),
      raised: mix(raised, other.raised),
      mark: mix(mark, other.mark),
      faint: mix(faint, other.faint),
      edge: mix(edge, other.edge),
    );
  }
}

const _heading = heading, _strong = strong, _body = body;

extension ShadeOf on BuildContext {
  Shade get shade => Theme.of(this).extension<Shade>() ?? Shade.light;
}

final lightTheme = _theme(Shade.light, Brightness.light);
final darkTheme = _theme(Shade.dark, Brightness.dark);

ThemeData _theme(Shade shade, Brightness brightness) => ThemeData(
  extensions: [shade],
  colorScheme: ColorScheme.fromSeed(seedColor: ink, brightness: brightness).copyWith(
    primary: shade.ink,
    onPrimary: shade.mark,
    surface: shade.page,
    onSurface: shade.ink,
    onSurfaceVariant: shade.muted,
    surfaceContainerLowest: shade.page,
    surfaceContainerLow: shade.page,
    surfaceContainer: shade.page,
    surfaceContainerHigh: shade.page,
    surfaceContainerHighest: shade.page,
    outline: const Color(0xFF8A8A8A),
    secondaryContainer: shade.line,
    onSecondaryContainer: shade.ink,
  ),
  scaffoldBackgroundColor: shade.page,
  appBarTheme: AppBarTheme(
    backgroundColor: shade.page,
    foregroundColor: shade.ink,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    centerTitle: true,
    titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: shade.ink),
    systemOverlayStyle: (brightness == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
        .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
  ),
  actionIconTheme: ActionIconThemeData(
    backButtonIconBuilder: (_) => const SignIcon(Sign.back),
    closeButtonIconBuilder: (_) => const SignIcon(Sign.close),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      foregroundColor: shade.ink,
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);

/// The app's sign: a microphone, or another [icon], in rings of dots.
/// [filled] of the 36 dots around it are lit, and new ones light up one after another.
/// Without [filled] there are only small dots.
class DotRing extends StatelessWidget {
  const DotRing({super.key, this.filled, required this.icon, required this.size, this.live = true});
  final int? filled;
  final Sign icon;
  final double size;

  /// The small dots breathe.
  final bool live;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: (filled ?? 0).toDouble()),
                duration: const Duration(milliseconds: 700),
                curve: easeOut,
                builder: (context, lit, _) => live
                    ? Loop(
                        seconds: 3,
                        builder: (context, time) =>
                            CustomPaint(painter: _RingPainter(filled == null ? null : lit, time)),
                      )
                    : CustomPaint(painter: _RingPainter(filled == null ? null : lit, null)),
              ),
            ),
            Container(
              width: size * .45,
              height: size * .45,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: SignIcon(icon, color: ink, size: size * .21),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.lit, this.time);
  final double? lit;
  final double? time;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 260;
    final centre = size.center(Offset.zero);
    final big = lit;
    final rings = big == null ? const [68.0, 80.0, 92.0, 104.0, 116.0] : const [104.0, 116.0, 128.0];
    for (var i = 0; i < 36; i++) {
      final direction = Offset.fromDirection(2 * pi * i / 36 - pi / 2);
      if (big != null) {
        canvas.drawCircle(
          centre + direction * 88 * unit,
          5 * unit,
          Paint()..color = Color.lerp(const Color(0xFF4A4A4A), Colors.white, (big - i).clamp(0, 1))!,
        );
      }
      for (final (k, r) in rings.indexed) {
        final breath = time == null ? .1 : sin(time! * 2 * pi / 3 - k) * .5 + .5;
        canvas.drawCircle(
          centre + direction * r * unit,
          (1.2 + breath) * unit,
          Paint()..color = Colors.white.withValues(alpha: .25 + .65 * breath),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.lit != lit || old.time != time;
}

/// The one black surface of a page.
class BlackCard extends StatelessWidget {
  const BlackCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: context.shade.card, borderRadius: BorderRadius.circular(32)),
    padding: padding,
    child: child,
  );
}

/// Rows that belong together, with a thin line between them.
class Group extends StatelessWidget {
  const Group({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: context.shade.soft,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, indent: 74, endIndent: 20, color: context.shade.line),
            child,
          ],
        ],
      ),
    ),
  );
}

/// One row of a [Group].
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.icon, this.value, this.onTap});
  final String label;
  final Sign icon;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(25, 10, 20, 10),
        child: Row(
          children: [
            SignIcon(icon, color: context.shade.ink),
            const SizedBox(width: 25),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text(label, style: context.shade.strong.copyWith(fontSize: 17, fontWeight: FontWeight.w500)),
                  if (value != null) Text(value!, style: context.shade.body),
                ],
              ),
            ),
            if (onTap != null) const SignIcon(Sign.next, color: Color(0xFF8A8A8A)),
          ],
        ),
      ),
    ),
  );
}

/// An icon on a round surface.
class Disc extends StatelessWidget {
  const Disc(this.icon, {super.key, this.size = 44, this.color, this.mark});
  final Sign icon;
  final double size;
  final Color? color;
  final Color? mark;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    width: size,
    height: size,
    decoration: BoxDecoration(color: color ?? context.shade.ink, shape: BoxShape.circle),
    child: SignIcon(icon, size: size * .56, color: mark ?? context.shade.mark),
  );
}

/// What a button does, in two or three words.
class Hint extends StatelessWidget {
  const Hint(this.icon, this.text, {super.key, this.dark = false});
  final Sign icon;
  final String text;
  final bool dark;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Disc(icon, size: 26, color: dark ? null : context.shade.soft, mark: dark ? null : context.shade.ink),
      const SizedBox(width: 9),
      Flexible(child: Text(text, style: context.shade.body)),
    ],
  );
}
