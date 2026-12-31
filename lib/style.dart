import 'dart:math';

import 'package:material_ui/material_ui.dart';

const ink = Color(0xFF111111);
const muted = Color(0xFF5F5F5F);
const card = Color(0xFFF7F7F7);
const line = Color(0xFFE2E2E2);

/// Only setup has colour. The app itself stays black and white.
const lilac = Color(0xFFCFC5F3);
const lilacDeep = Color(0xFF5A4A9C);
const lilacSoft = Color(0xFFECE7FB);

const title = TextStyle(fontFamily: 'serif', fontSize: 32, height: 1.2, color: ink);
const body = TextStyle(fontSize: 16, height: 1.5, color: muted);

final theme = ThemeData(
  colorScheme: const ColorScheme.light(
    primary: ink,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: ink,
    outline: Color(0xFF8A8A8A),
    secondaryContainer: Color(0xFFEDEDED),
    onSecondaryContainer: ink,
  ),
  scaffoldBackgroundColor: Colors.white,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: TextStyle(fontFamily: 'serif', fontSize: 24, color: ink),
  ),
  navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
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
      foregroundColor: ink,
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);

/// The dotted ring. [filled] of its 36 dots are lit, and new ones light up one after another.
class DotRing extends StatelessWidget {
  const DotRing({super.key, required this.filled, required this.icon, this.size = 240, this.dark = false});
  final int filled;
  final IconData icon;
  final double size;

  /// Drawn on black.
  final bool dark;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: filled.toDouble()),
        duration: const Duration(milliseconds: 700),
        curve: const Cubic(.23, 1, .32, 1),
        builder: (context, lit, child) => CustomPaint(painter: _RingPainter(lit, dark), child: child),
        child: Center(
          child: Container(
            width: size * .4,
            height: size * .4,
            decoration: BoxDecoration(color: dark ? Colors.white : ink, shape: BoxShape.circle),
            child: Icon(icon, color: dark ? ink : Colors.white, size: size * .16),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.lit, this.dark);
  final double lit;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 260;
    final centre = size.center(Offset.zero);
    final off = dark ? const Color(0xFF4A4A4A) : const Color(0xFFD2D2D2);
    final on = dark ? Colors.white : ink;
    for (var i = 0; i < 36; i++) {
      final direction = Offset.fromDirection(2 * pi * i / 36 - pi / 2);
      canvas.drawCircle(
        centre + direction * 88 * unit,
        5 * unit,
        Paint()..color = Color.lerp(off, on, (lit - i).clamp(0, 1))!,
      );
      for (final r in const [104.0, 116.0]) {
        canvas.drawCircle(centre + direction * r * unit, 1.3 * unit, Paint()..color = const Color(0xFF7D7D7D));
      }
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.lit != lit || old.dark != dark;
}

/// The small heading above a group of rows.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: muted),
      ),
    ),
  );
}

/// The bordered surface every row sits on.
class RowCard extends StatelessWidget {
  const RowCard({super.key, required this.child, this.color = card, this.edge = line});
  final Widget child;
  final Color color;
  final Color edge;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: color,
      animationDuration: const Duration(milliseconds: 180),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: edge),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );
}

/// A row used on Home and Settings.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.icon, this.value, this.onTap});
  final String label;
  final IconData icon;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => RowCard(
    child: ListTile(
      minTileHeight: 64,
      leading: Icon(icon, color: ink),
      title: Text(label, style: const TextStyle(fontSize: 16, color: ink)),
      subtitle: value == null ? null : Text(value!, style: const TextStyle(fontSize: 15, color: muted)),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right, color: muted),
      onTap: onTap,
    ),
  );
}

/// One language to choose from. The chosen one is black.
class LanguageCard extends StatelessWidget {
  const LanguageCard({super.key, required this.name, required this.ownName, required this.chosen, required this.onTap});
  final String name;
  final String ownName;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: chosen,
    button: true,
    child: RowCard(
      color: chosen ? ink : card,
      edge: chosen ? ink : line,
      child: ListTile(
        minTileHeight: 72,
        title: Text(ownName, style: TextStyle(fontSize: 19, color: chosen ? Colors.white : ink)),
        subtitle: name == ownName
            ? null
            : Text(name, style: TextStyle(fontSize: 15, color: chosen ? const Color(0xFFCFCFCF) : muted)),
        trailing: AnimatedScale(
          scale: chosen ? 1 : .9,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: chosen ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: const Icon(Icons.check, color: Colors.white),
          ),
        ),
        onTap: onTap,
      ),
    ),
  );
}
