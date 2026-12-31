import 'dart:math';

import 'package:material_ui/material_ui.dart';

const ink = Color(0xFF111111);
const muted = Color(0xFF5F5F5F);
const card = Color(0xFFF7F7F7);
const line = Color(0xFFE2E2E2);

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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      foregroundColor: ink,
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  ),
);

/// The dotted ring. [filled] of its 36 dots are black.
class DotRing extends StatelessWidget {
  const DotRing({super.key, required this.filled, required this.icon, this.size = 240});
  final int filled;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(filled),
        child: Center(
          child: Container(
            width: size * .4,
            height: size * .4,
            decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: size * .16),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.filled);
  final int filled;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 260;
    final centre = size.center(Offset.zero);
    for (var i = 0; i < 36; i++) {
      final direction = Offset.fromDirection(2 * pi * i / 36 - pi / 2);
      canvas.drawCircle(
        centre + direction * 88 * unit,
        5 * unit,
        Paint()..color = i < filled ? ink : const Color(0xFFD2D2D2),
      );
      for (final r in const [104.0, 116.0]) {
        canvas.drawCircle(centre + direction * r * unit, 1.3 * unit, Paint()..color = const Color(0xFF7D7D7D));
      }
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.filled != filled;
}

/// A bordered row used on Home and Settings.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, this.value, this.onTap});
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: card,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 60,
        title: Text(label, style: const TextStyle(fontSize: 16, color: ink)),
        subtitle: value == null ? null : Text(value!, style: const TextStyle(fontSize: 15, color: muted)),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right, color: muted),
        onTap: onTap,
      ),
    ),
  );
}
