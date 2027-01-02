import 'package:material_ui/material_ui.dart';

import '../guide.dart';
import '../icons.dart';
import '../motion.dart';
import '../style.dart';
import 'step.dart';

const _grey = Color(0xFFEFEFEF);

/// Asks for the first permission of the bubble: to show it over other apps.
class AppearPage extends StatefulWidget {
  const AppearPage({super.key, this.progress, this.onBack, this.onClose, required this.onOpen, this.onTurnOn});
  final double? progress;

  /// Null in setup, where nobody goes back.
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final VoidCallback onOpen;

  /// Set when Android already allows it and only the app's own switch is off.
  final VoidCallback? onTurnOn;

  @override
  State<AppearPage> createState() => _AppearPageState();
}

class _AppearPageState extends State<AppearPage> {
  final _spot = GlobalKey();

  @override
  Widget build(BuildContext context) => SetupFrame(
    progress: widget.progress,
    onBack: widget.onBack,
    onClose: widget.onClose,
    title: 'Let Wave Text appear over other apps',
    text: 'The bubble can’t work without this.',
    pose: Pose.left,
    spot: _spot,
    buttons: [
      widget.onTurnOn == null
          ? SetupButton('Open settings', onPressed: widget.onOpen)
          : SetupButton('Turn on', onPressed: widget.onTurnOn),
    ],
    children: [
      // The arrow starts right below the text.
      Transform.translate(
        offset: const Offset(0, -18),
        child: ExcludeSemantics(
          child: MediaQuery.withNoTextScaling(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(width: 342, height: 198, child: _Way(spot: _spot)),
            ),
          ),
        ),
      ),
    ],
  );
}

/// An arrow that runs through the bubble to the switch.
class _Way extends StatelessWidget {
  const _Way({required this.spot});
  final GlobalKey spot;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: still(context) ? Duration.zero : const Duration(milliseconds: 1300),
          curve: const Interval(.2, 1, curve: Curves.easeInOut),
          builder: (context, shown, _) => CustomPaint(painter: _ArrowPainter(shown)),
        ),
      ),
      Positioned(
        left: 143,
        top: 12,
        child: Container(
          width: 54,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xFFDAD0F8), borderRadius: BorderRadius.circular(17)),
          child: const Logo(width: 32),
        ),
      ),
      Positioned(
        left: 21,
        top: 98,
        width: 300,
        child: _Card(
          title: 'Wave Text',
          child: _Line(
            'Display over other apps',
            end: Later(
              delay: const Duration(milliseconds: 1500),
              builder: (context, on) => _Switch(on: on),
            ),
          ),
        ),
      ),
      Positioned(key: spot, left: 261, top: 190, width: 44, height: 1, child: const SizedBox()),
    ],
  );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.shown);
  final double shown;

  static final _line = drawing('M46 4C52 34 86 39 141 39H199C258 40 282 54 282 84');

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9B86DC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final part in _line.computeMetrics()) {
      if (shown > 0) canvas.drawPath(part.extractPath(0, part.length * shown), paint);
    }
    // The head opens once the line has arrived.
    final open = ((shown - .9) / .1).clamp(0.0, 1.0);
    if (open == 0) return;
    const tip = Offset(282, 88);
    for (final side in const [-1.0, 1.0]) {
      canvas.drawLine(tip, tip + Offset(12 * side, -14) * open, paint);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.shown != shown;
}

/// Shown in full before Android's Accessibility page can open.
class ConsentPage extends StatelessWidget {
  const ConsentPage({super.key, required this.onAgree, required this.onRefuse});

  /// The only way to Android's Accessibility page.
  final VoidCallback onAgree;
  final VoidCallback onRefuse;

  static const _parts = [
    (
      'Accessibility permission required',
      'Wave Text needs Android’s Accessibility permission to show the bubble and to type the words you speak '
          'directly into other apps.',
    ),
    (
      'We limit what we access',
      'The bubble appears only while you are in a text field. It does not appear in password or number fields, '
          'and it cannot read the rest of your screen.',
    ),
    (
      'We respect your privacy',
      'What you say is turned into text on your phone. Your voice and your text are not saved, and not sent anywhere.',
    ),
    (
      'Why Wave Text needs this',
      'You speak in one app after another: messages, emails, notes. Android lets an app type into other apps only '
          'with this permission.',
    ),
    (
      'What Wave Text accesses',
      '• That you are in a text field, and what kind of field it is (to know when to show the bubble)\n'
          '• Where the cursor is (to put your words in the right place)\n'
          '• The text right before the cursor (to add a space where one is needed, and to find the words you just spoke)',
    ),
    (
      'How we protect your data',
      '• Wave Text does NOT type into password fields\n'
          '• Wave Text does NOT read the rest of your screen\n'
          '• Wave Text does NOT save or send what you say\n'
          '• You can turn this off at any time in the app',
    ),
  ];

  @override
  Widget build(BuildContext context) => SetupFrame(
    title: 'Accessibility permission required',
    buttons: [
      SetupButton('Agree', onPressed: onAgree),
      SetupButton('Not now', onPressed: onRefuse, quiet: true),
    ],
    children: [
      Container(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
        decoration: BoxDecoration(color: const Color(0xFFF2F2F2), borderRadius: BorderRadius.circular(22)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, (title, text)) in _parts.indexed) ...[
              if (i > 0) const SizedBox(height: 22),
              Text(title, style: strong.copyWith(fontSize: 17, height: 1.45)),
              Text(text, style: body.copyWith(fontSize: 17, height: 1.45, color: const Color(0xFF333333))),
            ],
          ],
        ),
      ),
    ],
  );
}

/// What to do on Android's Accessibility page.
class TurnOnPage extends StatefulWidget {
  const TurnOnPage({super.key, this.progress, this.onBack, this.onClose, required this.onPressed});
  final double? progress;

  /// Null in setup, where nobody goes back.
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final VoidCallback onPressed;

  @override
  State<TurnOnPage> createState() => _TurnOnPageState();
}

class _TurnOnPageState extends State<TurnOnPage> {
  final _spot = GlobalKey();

  @override
  Widget build(BuildContext context) => SetupFrame(
    progress: widget.progress,
    onBack: widget.onBack,
    onClose: widget.onClose,
    title: 'Turn on Wave Text',
    pose: Pose.rise,
    spot: _spot,
    buttons: [SetupButton('Open settings', onPressed: widget.onPressed)],
    children: [
      const _Do(1, 'Open this list', _Line('Downloaded apps')),
      const _Do(2, 'Turn this on', _Line('Use Wave Text', end: _Switch(on: true))),
      Stack(
        children: [
          const _Do(
            3,
            'Leave the shortcut off',
            _Line(
              'Wave Text shortcut',
              end: Stack(
                alignment: Alignment.centerRight,
                children: [
                  _Switch(on: false),
                  Padding(
                    padding: EdgeInsets.only(right: 3),
                    child: SignIcon(Sign.close, size: 26, color: ink),
                  ),
                ],
              ),
            ),
          ),
          Positioned(key: _spot, right: 14, bottom: 8, width: 44, height: 1, child: const SizedBox()),
        ],
      ),
    ],
  );
}

class _Do extends StatelessWidget {
  const _Do(this.number, this.text, this.child);
  final int number;
  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
              child: Text(
                '$number',
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: strong.copyWith(fontSize: 17))),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 36),
          child: _Card(child: child),
        ),
      ],
    ),
  );
}

/// A piece of Android's settings.
class _Card extends StatelessWidget {
  const _Card({this.title, required this.child});
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(color: _grey, borderRadius: BorderRadius.circular(18)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 7, 8, 9),
            child: Text(title!, textAlign: TextAlign.center, style: strong.copyWith(fontSize: 17)),
          ),
        child,
      ],
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.text, {this.end});
  final String text;
  final Widget? end;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 50),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        Expanded(child: Text(text, style: strong.copyWith(fontSize: 16))),
        ?end,
      ],
    ),
  );
}

class _Switch extends StatelessWidget {
  const _Switch({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 240),
    curve: easeInOut,
    width: 50,
    height: 30,
    padding: const EdgeInsets.all(4),
    alignment: on ? Alignment.centerRight : Alignment.centerLeft,
    decoration: BoxDecoration(color: on ? ink : const Color(0xFFCFCFCF), borderRadius: BorderRadius.circular(15)),
    child: Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
    ),
  );
}
