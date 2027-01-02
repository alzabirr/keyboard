import 'package:material_ui/material_ui.dart';

/// Every icon of the app: one thin round line on a 24 by 24 grid.
/// The keyboard and the bubble use the same drawings, in res/drawable.
enum Sign {
  house(
    'M4 10.7C4 9.9 4.3 9.2 4.9 8.7L10.6 4.1C11.4 3.4 12.6 3.4 13.4 4.1L19.1 8.7C19.7 9.2 20 9.9 20 10.7V16.5C20 18.7 18.7 20 16.5 20H7.5C5.3 20 4 18.7 4 16.5ZM9.5 15.8H14.5',
  ),
  globe(
    'M12 3.5C16.69 3.5 20.5 7.31 20.5 12C20.5 16.69 16.69 20.5 12 20.5C7.31 20.5 3.5 16.69 3.5 12C3.5 7.31 7.31 3.5 12 3.5ZM3.5 12H20.5M12 3.5C15.2 6.8 15.2 17.2 12 20.5C8.8 17.2 8.8 6.8 12 3.5Z',
  ),
  find(
    'M10.8 4.5C14.28 4.5 17.1 7.32 17.1 10.8C17.1 14.28 14.28 17.1 10.8 17.1C7.32 17.1 4.5 14.28 4.5 10.8C4.5 7.32 7.32 4.5 10.8 4.5ZM15.4 15.4L19.5 19.5',
  ),
  sliders(
    'M4 8H11.4M14 5.4C15.44 5.4 16.6 6.56 16.6 8C16.6 9.44 15.44 10.6 14 10.6C12.56 10.6 11.4 9.44 11.4 8C11.4 6.56 12.56 5.4 14 5.4ZM16.6 8H20M4 16H7.4M10 13.4C11.44 13.4 12.6 14.56 12.6 16C12.6 17.44 11.44 18.6 10 18.6C8.56 18.6 7.4 17.44 7.4 16C7.4 14.56 8.56 13.4 10 13.4ZM12.6 16H20',
  ),
  mic(
    'M12 3.5C13.9 3.5 15.2 4.9 15.2 6.7V11C15.2 12.8 13.9 14.2 12 14.2C10.1 14.2 8.8 12.8 8.8 11V6.7C8.8 4.9 10.1 3.5 12 3.5ZM5.5 11.3C5.5 15 8.3 17.5 12 17.5C15.7 17.5 18.5 15 18.5 11.3M12 17.5V20.5',
  ),
  micOff(
    'M8.8 10.9V11C8.8 12.8 10.1 14.2 12 14.2M9.2 5.2C9.7 4.2 10.7 3.5 12 3.5C13.9 3.5 15.2 4.9 15.2 6.7V10.8M5.5 11.3C5.5 15 8.3 17.5 12 17.5C12.9 17.5 13.8 17.3 14.6 17M18.5 11.3C18.5 12.2 18.3 13 18 13.7M12 17.5V20.5M4.5 4.5L19.5 19.5',
  ),
  keyboard(
    'M7.5 6H16.5C19.2 6 20.5 7.3 20.5 10V14C20.5 16.7 19.2 18 16.5 18H7.5C4.8 18 3.5 16.7 3.5 14V10C3.5 7.3 4.8 6 7.5 6ZM7.6 10H7.7M12 10H12.1M16.4 10H16.5M9 14H15',
  ),

  /// The bubble and its voice.
  voice('M4.5 10.5V13.5M8.2 7.5V16.5M12 4.5V19.5M15.8 7.5V16.5M19.5 10.5V13.5'),
  check('M5.5 12.8L10 17.2L18.8 7.3'),
  close('M7 7L17 17M17 7L7 17'),
  move(
    'M12 4V20M4 12H20M9.5 6.5L12 4L14.5 6.5M9.5 17.5L12 20L14.5 17.5M6.5 9.5L4 12L6.5 14.5M17.5 9.5L20 12L17.5 14.5',
  ),

  /// No internet.
  offline(
    'M4 10C4.6 9.4 5.3 8.9 6 8.5M12.5 7C15.3 7 18 8.1 20 10M7.6 13.8C8.3 13.1 9.1 12.6 10 12.3M12 17.7H12.1M5 4.5L19 18.5',
  ),
  play(
    'M12 3.5C16.69 3.5 20.5 7.31 20.5 12C20.5 16.69 16.69 20.5 12 20.5C7.31 20.5 3.5 16.69 3.5 12C3.5 7.31 7.31 3.5 12 3.5ZM10.4 9.2V14.8L14.9 12Z',
  ),
  moon(
    'M19.8 14.2C18.8 14.6 17.8 14.8 16.7 14.8C12.5 14.8 9.2 11.5 9.2 7.3C9.2 6.2 9.4 5.2 9.8 4.2C6.5 5.2 4.2 8.2 4.2 11.8C4.2 16.3 7.7 19.8 12.2 19.8C15.8 19.8 18.8 17.5 19.8 14.2Z',
  ),
  person(
    'M12 3.5C13.05 3.5 13.9 4.35 13.9 5.4C13.9 6.45 13.05 7.3 12 7.3C10.95 7.3 10.1 6.45 10.1 5.4C10.1 4.35 10.95 3.5 12 3.5ZM5 10C9.5 11.4 14.5 11.4 19 10M12 11.2V14.5M8.8 20L12 14.5L15.2 20',
  ),
  pen(
    'M14.7 5.3C15.7 4.3 17.3 4.3 18.3 5.3L18.7 5.7C19.7 6.7 19.7 8.3 18.7 9.3L9.5 18.5C9 19 8.3 19.3 7.6 19.4L4.5 19.5L4.6 16.4C4.7 15.7 5 15 5.5 14.5ZM12.8 7.2L16.8 11.2',
  ),
  info(
    'M12 3.5C16.69 3.5 20.5 7.31 20.5 12C20.5 16.69 16.69 20.5 12 20.5C7.31 20.5 3.5 16.69 3.5 12C3.5 7.31 7.31 3.5 12 3.5ZM12 11.6V16M12 8H12.1',
  ),
  lock(
    'M8.5 10.5H15.5C17.7 10.5 19 11.8 19 14V16.5C19 18.7 17.7 20 15.5 20H8.5C6.3 20 5 18.7 5 16.5V14C5 11.8 6.3 10.5 8.5 10.5ZM8.3 10.5V7.5C8.3 5.3 9.8 3.8 12 3.8C14.2 3.8 15.7 5.3 15.7 7.5V10.5M10.3 15.3H13.7',
  ),
  page(
    'M9 3.8H13L19 9.8V16.2C19 18.9 17.7 20.2 15 20.2H9C6.3 20.2 5 18.9 5 16.2V7.8C5 5.1 6.3 3.8 9 3.8ZM9.3 12H14.7M9.3 16H12.5',
  ),
  bin(
    'M4.5 7H19.5M9 7V6.2C9 4.7 9.8 4 11.2 4H12.8C14.2 4 15 4.7 15 6.2V7M6.3 7L7 16.5C7.2 18.9 8.3 20 10.5 20H13.5C15.7 20 16.8 18.9 17 16.5L17.7 7M10.3 15.5H13.7',
  ),
  next('M9.5 6.5L15 12L9.5 17.5'),
  back('M19.5 12H4.5M10.5 6L4.5 12L10.5 18'),

  /// Could be chosen.
  circle(
    'M12 3.5C16.69 3.5 20.5 7.31 20.5 12C20.5 16.69 16.69 20.5 12 20.5C7.31 20.5 3.5 16.69 3.5 12C3.5 7.31 7.31 3.5 12 3.5Z',
  ),
  chat(
    'M8 4.5H16C18.7 4.5 20 5.8 20 8.5V12.5C20 15.2 18.7 16.5 16 16.5H12.5L8 20V16.5C5.3 16.5 4 15.2 4 12.5V8.5C4 5.8 5.3 4.5 8 4.5ZM9.5 10.5H14.5',
  ),
  mail(
    'M7.5 5.5H16.5C19.2 5.5 20.5 6.8 20.5 9.5V14.5C20.5 17.2 19.2 18.5 16.5 18.5H7.5C4.8 18.5 3.5 17.2 3.5 14.5V9.5C3.5 6.8 4.8 5.5 7.5 5.5ZM7.5 9.8L12 13L16.5 9.8',
  ),
  note('M8 4H16C18.7 4 20 5.3 20 8V13.5L13.5 20H8C5.3 20 4 18.7 4 16V8C4 5.3 5.3 4 8 4ZM8.5 9H15.5M8.5 13H11.5'),

  /// On the keys of a drawn keyboard.
  shift('M12 4.5L19.5 12H15.5V18.5H8.5V12H4.5Z'),
  erase('M9 5.5H20.5V18.5H9L3.5 12ZM12 9.5L17 14.5M17 9.5L12 14.5'),
  enter('M19.5 6V11C19.5 13 18.5 14 16.5 14H5M9 10L5 14L9 18');

  const Sign(this._data);
  final String _data;

  static final _paths = <Sign, Path>{};
  Path get _path => _paths[this] ??= drawing(_data);
}

/// Draws a [Sign] the way [Icon] draws a letter of an icon font.
class SignIcon extends StatelessWidget {
  const SignIcon(this.sign, {super.key, this.size = 24, this.color});
  final Sign sign;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Center(
    // Keeps its size in the middle of a bigger box, as Icon does.
    widthFactor: 1,
    heightFactor: 1,
    child: CustomPaint(
      size: Size.square(size),
      painter: _SignPainter(sign, color ?? IconTheme.of(context).color ?? Colors.black),
    ),
  );
}

class _SignPainter extends CustomPainter {
  const _SignPainter(this.sign, this.color);
  final Sign sign;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        sign._path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_SignPainter old) => old.sign != sign || old.color != color;
}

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
