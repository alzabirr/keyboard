import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../motion.dart';
import '../style.dart';
import 'how.dart';
import 'step.dart';

const _accent = Color(0xFFDAD0F8);
const _quiet = Color(0xFFBDBDBD);

/// A page of setup before Android asks something: a phone shows what to tap there.
class AskPage extends StatelessWidget {
  const AskPage({
    super.key,
    this.progress,
    this.onBack,
    this.onClose,
    required this.title,
    required this.label,
    required this.sheet,
    required this.button,
    required this.onPressed,
    required this.onSkip,
  });
  final double? progress;

  /// Null in setup, where nobody goes back.
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final String title;

  /// The picture in words.
  final String label;
  final AskSheet sheet;
  final String button;
  final VoidCallback onPressed;
  final VoidCallback onSkip;

  /// As high as the page allows. The line with Back and Close needs room too.
  double _height(BuildContext context) {
    final screen = MediaQuery.of(context);
    final rest = onBack == null && onClose == null ? 312 : 350;
    return (screen.size.height - screen.viewPadding.vertical - rest).clamp(260.0, 560.0);
  }

  @override
  Widget build(BuildContext context) => SetupFrame(
    progress: progress,
    onBack: onBack,
    onClose: onClose,
    title: title,
    buttons: [
      SetupButton(button, onPressed: onPressed),
      SetupButton('Not now', onPressed: onSkip, quiet: true),
    ],
    children: [
      Container(
        height: _height(context),
        decoration: BoxDecoration(color: phoneCard, borderRadius: BorderRadius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          label: label,
          child: ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, box) {
                // The answers stay readable on a short screen. Only the phone above them is cut off.
                final scale = min(1.2, min(box.maxWidth / 340, box.maxHeight / 312));
                return FittedBox(
                  child: SizedBox(
                    width: box.maxWidth / scale,
                    height: box.maxHeight / scale,
                    child: MediaQuery.withNoTextScaling(
                      child: RepaintBoundary(
                        child: Loop(
                          seconds: sheet.seconds,
                          rest: sheet.rest,
                          builder: (context, time) =>
                              _Phone(logo: box.maxHeight / scale > 410, children: sheet.build(time)),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ],
  );
}

/// What Android shows, with colour only on what has to be tapped next.
enum AskSheet {
  microphone(seconds: 2.6, rest: 1.2),
  enable(seconds: 5, rest: 3.4),
  pick(seconds: 3.4, rest: 1.2);

  const AskSheet({required this.seconds, required this.rest});
  final double seconds;

  /// The moment that is shown without motion.
  final double rest;

  List<Widget> build(double time) => switch (this) {
    microphone => [
      const _Mark(Sign.mic),
      _Row(chosen: true, finger: time, child: const _Name('While using the app')),
      const _Row(child: _Name('Only this time')),
      const _Row(child: _Name('Don’t allow')),
    ],
    enable => [
      const _Mark(Sign.keyboard),
      const _Row(child: _Line('Your other keyboard', end: _Switch(on: true))),
      _Row(
        chosen: time < 2.2,
        finger: time,
        reach: 19,
        child: _Line(
          'Wave Text',
          end: _Switch(on: time > .95, dark: time < 2.2),
        ),
      ),
      Row(
        spacing: 6,
        children: [
          const Expanded(child: _Row(child: _Name('Cancel'))),
          Expanded(
            child: _Row(chosen: time >= 2.2, finger: time - 2.3, child: const _Name('OK')),
          ),
        ],
      ),
    ],
    pick => [
      const _Mark(Sign.keyboard),
      _Row(
        child: _Line('Your other keyboard', end: _Dot(on: time < .95)),
      ),
      _Row(
        chosen: true,
        finger: time,
        reach: 46,
        child: _Line('Wave Text', end: _Dot(on: time >= .95, dark: true)),
      ),
    ],
  };
}

class _Mark extends StatelessWidget {
  const _Mark(this.sign);
  final Sign sign;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SignIcon(sign, size: 32, color: _accent),
  );
}

/// One line on the sheet. The [finger] that taps it has its own time.
class _Row extends StatelessWidget {
  const _Row({required this.child, this.chosen = false, this.finger, this.reach = 9});
  final Widget child;
  final bool chosen;
  final double? finger;

  /// From the right edge to the finger.
  final double reach;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Stack(
      alignment: Alignment.centerRight,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 50,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: chosen ? _accent : const Color(0xFF3A3A3A),
            borderRadius: BorderRadius.circular(14),
          ),
          child: DefaultTextStyle.merge(
            style: strong.copyWith(fontSize: 16, color: chosen ? ink : _quiet),
            child: child,
          ),
        ),
        if (finger != null) Positioned(right: reach, child: _Finger(finger!)),
      ],
    ),
  );
}

class _Name extends StatelessWidget {
  const _Name(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, maxLines: 1);
}

class _Line extends StatelessWidget {
  const _Line(this.name, {required this.end});
  final String name;
  final Widget end;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(name, maxLines: 1)),
      end,
    ],
  );
}

class _Switch extends StatelessWidget {
  const _Switch({required this.on, this.dark = false});
  final bool on;

  /// On a light row.
  final bool dark;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 220),
    curve: easeInOut,
    width: 46,
    height: 28,
    padding: const EdgeInsets.all(4),
    alignment: on ? Alignment.centerRight : Alignment.centerLeft,
    decoration: BoxDecoration(
      color: dark ? (on ? ink : const Color(0xFFA79CCB)) : (on ? _quiet : const Color(0xFF666666)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(color: dark ? Colors.white : const Color(0xFF3A3A3A), shape: BoxShape.circle),
    ),
  );
}

/// One of several to choose from.
class _Dot extends StatelessWidget {
  const _Dot({required this.on, this.dark = false});
  final bool on;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? ink : _quiet;
    return Container(
      width: 24,
      height: 24,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: on
          ? DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            )
          : null,
    );
  }
}

/// It comes, presses and goes.
class _Finger extends StatelessWidget {
  const _Finger(this.time);
  final double time;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: (time / .35).clamp(0.0, 1.0) - ((time - 1.9) / .35).clamp(0.0, 1.0),
    child: Transform.scale(
      scale: 1 - .2 * sin(((time - .7) / .5).clamp(0.0, 1.0) * pi),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x808E7FD0),
          border: Border.all(color: lilacDeep, width: 2),
        ),
      ),
    ),
  );
}

/// The lower part of a phone with a sheet on it.
class _Phone extends StatelessWidget {
  const _Phone({required this.logo, required this.children});

  /// Whether the logo above the sheet is in sight as a whole.
  final bool logo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => OverflowBox(
    // Begins above the card, so only its lower end is seen.
    alignment: Alignment.bottomCenter,
    minWidth: 0,
    minHeight: 0,
    maxHeight: double.infinity,
    child: Container(
      width: 290,
      height: 620,
      margin: const EdgeInsets.only(bottom: 24),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: phoneCard, borderRadius: BorderRadius.circular(38)),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: Colors.white, width: 2.5),
        borderRadius: BorderRadius.circular(38),
      ),
      child: Stack(
        children: [
          if (logo)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 322,
              child: Center(child: Logo(width: 62, color: Colors.white)),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 20, 14, 34),
              decoration: const BoxDecoration(
                color: Color(0xFF2C2C2C),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(children: children),
            ),
          ),
        ],
      ),
    ),
  );
}
