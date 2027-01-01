import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../guide.dart';
import '../icons.dart';
import '../keyboard.dart';
import '../motion.dart';
import '../style.dart';
import 'step.dart';

enum _Step { welcome, anyApp, language, way, demo, privacy, allow, pick, microphone, tryIt, ready }

/// First run. Permission steps follow the real state of the phone and are skipped when already given.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.model, this.onClose});
  final KeyboardModel model;

  /// Set when someone looks at the introduction again from Settings.
  final VoidCallback? onClose;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  _Step _step = _Step.welcome;
  Way _way = Way.bubble;

  KeyboardStatus get _status => widget.model.status!;

  @override
  void initState() {
    super.initState();
    if (_status.keyboard) _way = Way.keyboard;
    // Android may have closed the app while its settings were open. Go on from there.
    if (widget.onClose == null && (_status.bubble || _status.enabled)) {
      _way = _status.bubble ? Way.bubble : Way.keyboard;
      _step = _skip(_Step.allow, 1);
    }
    widget.model.addListener(_update);
  }

  @override
  void dispose() {
    widget.model.removeListener(_update);
    super.dispose();
  }

  void _update() => setState(() => _step = _skip(_step, 1));

  bool _needed(_Step step) => switch (step) {
    _Step.allow || _Step.pick || _Step.microphone => _missing(_status, _way).contains(step),
    // Without a permission there is nothing to try yet.
    _Step.tryIt => _status.ready,
    _ => true,
  };

  _Step _skip(_Step step, int by) {
    while (!_needed(step)) {
      step = _Step.values[step.index + by];
    }
    return step;
  }

  void _go(int by) => setState(() => _step = _skip(_Step.values[_step.index + by], by));
  void _next() => _go(1);

  void _back() {
    if (_step != _Step.welcome) return _go(-1);
    widget.onClose?.call();
  }

  Future<void> _finish() async {
    final close = widget.onClose;
    if (close != null) return close();
    await widget.model.finishSetup();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == _Step.welcome,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _back();
    },
    child: AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (_step == _Step.welcome)
                Container(
                  height: 56,
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Semantics(label: 'Wave Text', child: const Logo(width: 50)),
                )
              else
                _Progress(
                  value: _step.index / _Step.ready.index,
                  onBack: _back,
                  action: switch (_step) {
                    _Step.tryIt => TextButton(onPressed: _next, child: const Text('Skip')),
                    _ when widget.onClose != null => TextButton(onPressed: widget.onClose, child: const Text('Close')),
                    _ => null,
                  },
                ),
              Expanded(
                child: _Turn(
                  child: KeyedSubtree(key: ValueKey(_step), child: _page()),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _page() => switch (_step) {
    _Step.welcome => StepPage(
      heading: 'Talk instead of typing',
      text: 'Say it out loud. It types it for you, in any app.',
      pose: Pose.right,
      spot: 1,
      talks: true,
      tells: true,
      footer: const _Message(),
      button: 'Get started',
      onPressed: _next,
    ),
    _Step.anyApp => StepPage(
      heading: 'Use it in any app',
      text: 'Tap where you write, then talk.',
      pose: Pose.left,
      spot: 0,
      overlap: 190,
      beside: 176,
      art: (spots) => _Apps(spot: spots.first),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.language => StepPage(
      heading: 'Which language do you speak?',
      text: 'You can change it at any time.',
      pose: Pose.rise,
      spot: 0,
      art: (spots) => Column(
        children: [
          // Bengali is chosen at first and stands last, right above her finger.
          for (final language in _status.languages.reversed)
            Choice(
              name: language.name,
              chosen: language.code == _status.language.code,
              spot: language == _status.languages.first ? spots.first : null,
              onTap: () => widget.model.setLanguage(language),
            ),
        ],
      ),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.way => StepPage(
      heading: 'How do you want to talk?',
      text: 'You can add the other one later.',
      pose: _way == Way.bubble ? Pose.right : Pose.left,
      spot: _way == Way.bubble ? 0 : 1,
      art: (spots) => _Ways(way: _way, spots: spots, onChanged: (way) => setState(() => _way = way)),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.demo => StepPage(
      heading: 'See how it works',
      text: '✓ keeps the words. ✕ removes them.',
      pose: Pose.left,
      spot: 0,
      talks: true,
      art: (spots) => _Dictation(spot: spots.first),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.privacy => StepPage(
      heading: 'Your voice stays here',
      text: 'What you say never leaves your phone.',
      pose: Pose.hush,
      art: (_) => const _Promises(),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.allow ||
    _Step.pick ||
    _Step.microphone => _PermissionPage(model: widget.model, way: _way, step: _step, onSkip: _next),
    _Step.tryIt => _TryStep(status: _status, onNext: _next),
    _Step.ready => StepPage(
      heading: _status.ready ? 'You’re all set' : 'Almost there',
      text: _status.ready
          ? 'Tap a text field in any app and talk.'
          : 'Something is still turned off. You can turn it on from Home at any time.',
      pose: _status.ready ? Pose.cheer : Pose.rise,
      talks: _status.ready,
      button: 'Finish',
      onPressed: _finish,
    ),
  };
}

/// Lets the page before slide away while the next one arrives.
class _Turn extends StatelessWidget {
  const _Turn({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: still(context) ? Duration.zero : const Duration(milliseconds: 320),
    reverseDuration: still(context) ? Duration.zero : const Duration(milliseconds: 170),
    switchInCurve: easeOut,
    switchOutCurve: Curves.easeIn,
    layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
    transitionBuilder: (child, shown) => AnimatedBuilder(
      animation: shown,
      builder: (context, child) {
        final leaving = shown.status == AnimationStatus.reverse;
        return IgnorePointer(
          // A second tap must not count for the page that is already leaving.
          ignoring: leaving,
          child: FractionalTranslation(translation: Offset(leaving ? (shown.value - 1) * .3 : 0, 0), child: child),
        );
      },
      child: FadeTransition(opacity: shown, child: child),
    ),
    child: child,
  );
}

/// What Android still has to allow for one way to talk, in order.
List<_Step> _missing(KeyboardStatus status, Way way) => [
  if (way == Way.bubble && !status.bubble || way == Way.keyboard && !status.enabled) _Step.allow,
  if (way == Way.keyboard && !status.selected) _Step.pick,
  if (!status.microphone) _Step.microphone,
];

/// What Android still needs before a switch in Home or Settings can turn on. Closes by itself.
class AddWayScreen extends StatefulWidget {
  const AddWayScreen({super.key, required this.model, required this.way});
  final KeyboardModel model;
  final Way way;

  @override
  State<AddWayScreen> createState() => _AddWayScreenState();
}

class _AddWayScreenState extends State<AddWayScreen> {
  late _Step _step = _missing(widget.model.status!, widget.way).first;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_update);
  }

  @override
  void dispose() {
    widget.model.removeListener(_update);
    super.dispose();
  }

  void _update() {
    final missing = _missing(widget.model.status!, widget.way);
    if (missing.isNotEmpty) return setState(() => _step = missing.first);
    widget.model.removeListener(_update);
    // The explanation of the bubble may still be open on top.
    final route = ModalRoute.of(context);
    Navigator.of(context)
      ..popUntil((r) => r == route)
      ..pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: KeyedSubtree(
        key: ValueKey(_step),
        child: _PermissionPage(
          model: widget.model,
          way: widget.way,
          step: _step,
          onSkip: () => Navigator.of(context).pop(),
        ),
      ),
    ),
  );
}

class _PermissionPage extends StatelessWidget {
  const _PermissionPage({required this.model, required this.way, required this.step, required this.onSkip});
  final KeyboardModel model;
  final Way way;
  final _Step step;
  final VoidCallback onSkip;

  Future<void> _allowBubble(BuildContext context) async {
    // Agreed and allowed before, so only the switch is off.
    if (model.status!.bubbleAllowed) return model.switchBubble(true);
    final agreed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      sheetAnimationStyle: const AnimationStyle(curve: Cubic(.32, .72, 0, 1), duration: Duration(milliseconds: 320)),
      builder: (_) => const _Consent(),
    );
    if (agreed == true) await model.openBubbleSettings();
  }

  @override
  Widget build(BuildContext context) => switch ((step, way)) {
    (_Step.microphone, _) => StepPage(
      heading: 'Let it hear you',
      text: 'It listens only after you tap to talk.',
      pose: Pose.right,
      overlap: 60,
      beside: 124,
      art: (_) => const Align(alignment: Alignment.centerLeft, child: _Speech()),
      button: 'Allow microphone',
      onPressed: model.allowMicrophone,
      onSkip: onSkip,
    ),
    (_Step.pick, _) => StepPage(
      heading: 'Make it your keyboard',
      text: 'You can switch back at any time.',
      pose: Pose.left,
      spot: 0,
      art: (spots) => ExcludeSemantics(
        child: Later(
          delay: const Duration(milliseconds: 1300),
          builder: (context, picked) => Column(
            children: [
              Choice(name: 'Your other keyboard', chosen: !picked),
              Choice(name: 'Wave Text', chosen: picked, spot: spots.first),
            ],
          ),
        ),
      ),
      button: 'Choose keyboard',
      onPressed: model.chooseKeyboard,
      onSkip: onSkip,
    ),
    (_, Way.keyboard) => StepPage(
      heading: 'Turn on the keyboard',
      text: 'Switch it on, then come back here.',
      pose: Pose.rise,
      spot: 0,
      art: (spots) => _SwitchRow('Wave Text', spot: spots.first),
      button: 'Open Android settings',
      onPressed: model.openKeyboardSettings,
      onSkip: onSkip,
    ),
    _ => StepPage(
      heading: 'Allow the bubble',
      text: 'Switch it on, then come back here.',
      pose: Pose.left,
      spot: 0,
      art: (spots) => _SwitchRow('Wave Text bubble', spot: spots.first),
      button: model.status!.bubbleAllowed ? 'Turn on' : 'Open settings',
      onPressed: () => _allowBubble(context),
      onSkip: onSkip,
    ),
  };
}

/// Shown in full before Android's Accessibility page can open.
class _Consent extends StatelessWidget {
  const _Consent();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(header: true, child: const Text('What the bubble can see', style: heading)),
        const SizedBox(height: 16),
        const Text(
          'The bubble uses Android\'s Accessibility permission. With it, Android tells Wave Text when you are in '
          'a text field, what kind of field it is and where the cursor is, and lets it type the words you speak.\n\n'
          'It reads only the few characters next to the cursor, and never the rest of the screen or password fields. '
          'Nothing is saved or sent anywhere.\n\n'
          'You can turn it off in the app at any time.',
          style: body,
        ),
        const SizedBox(height: 24),
        SetupButton('Agree and open settings', onPressed: () => Navigator.of(context).pop(true)),
        const SizedBox(height: 12),
        SetupButton('Not now', onPressed: () => Navigator.of(context).pop(false), quiet: true),
      ],
    ),
  );
}

/// Five bars that fill as setup advances.
class _Progress extends StatelessWidget {
  const _Progress({required this.value, required this.onBack, this.action});
  final double value;
  final VoidCallback onBack;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Row(
      children: [
        IconButton(
          onPressed: onBack,
          tooltip: 'Back',
          icon: const SignIcon(Sign.back, color: ink),
        ),
        Expanded(
          child: Semantics(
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
                          color: ink,
                          backgroundColor: line,
                          // The row above already says it.
                          semanticsLabel: null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        ConstrainedBox(constraints: const BoxConstraints(minWidth: 48), child: action),
      ],
    ),
  );
}

/// What she says, written down word by word.
class _Message extends StatelessWidget {
  const _Message();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SetupBox(
      filled: true,
      radius: 20,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
        child: Row(
          children: [
            Expanded(
              child: Loop(
                seconds: 9,
                rest: 8,
                builder: (context, time) => Written(
                  'See you tomorrow at three.',
                  said: ((time - 1.2) / .45).floor(),
                  style: const TextStyle(fontSize: 21, height: 1.35, fontWeight: FontWeight.w600, color: ink),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Mic(size: 42),
          ],
        ),
      ),
    ),
  );
}

class _Apps extends StatelessWidget {
  const _Apps({required this.spot});
  final GlobalKey spot;

  static const _apps = [
    ('Messages', Sign.chat, lilacDeep),
    ('Email', Sign.mail, ink),
    ('Notes', Sign.note, Color(0xFF8E7FD0)),
  ];

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (name, icon, color) in _apps)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SetupBox(
                spot: name == _apps.last.$1 ? spot : null,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 11, 14, 11),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
                        child: SignIcon(icon, size: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Flexible(child: Text(name, style: strong.copyWith(fontSize: 16))),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Ways extends StatelessWidget {
  const _Ways({required this.way, required this.spots, required this.onChanged});
  final Way way;
  final List<GlobalKey> spots;
  final ValueChanged<Way> onChanged;

  @override
  Widget build(BuildContext context) {
    const ways = [(Way.bubble, 'Floating bubble'), (Way.keyboard, 'Voice keyboard')];
    // Large text needs the whole width.
    if (MediaQuery.textScalerOf(context).scale(16) > 21) {
      return Column(
        children: [
          for (final (i, (value, name)) in ways.indexed)
            Choice(name: name, chosen: way == value, spot: spots[i], onTap: () => onChanged(value)),
        ],
      );
    }
    return Row(
      children: [
        for (final (i, (value, name)) in ways.indexed) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              button: true,
              selected: way == value,
              child: SetupBox(
                key: spots[i],
                filled: way == value,
                faint: way != value,
                onTap: () => onChanged(value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Column(
                    children: [
                      ExcludeSemantics(child: _MiniScreen(way: value)),
                      const SizedBox(height: 10),
                      Text(name, textAlign: TextAlign.center, maxLines: 1, style: strong.copyWith(fontSize: 16)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The lower half of a phone with one of the two ways on it.
class _MiniScreen extends StatelessWidget {
  const _MiniScreen({required this.way});
  final Way way;

  static Widget _bar(double width) => Container(
    width: width,
    height: 7,
    margin: const EdgeInsets.only(bottom: 5),
    decoration: BoxDecoration(color: const Color(0xFFCFCFCF), borderRadius: BorderRadius.circular(4)),
  );

  @override
  Widget build(BuildContext context) => Container(
    width: 113,
    height: 80,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: ink, width: 2.5),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Stack(
      children: [
        Positioned(
          left: 9,
          top: 9,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_bar(48), _bar(30)]),
        ),
        if (way == Way.bubble) ...[
          Positioned(left: 9, bottom: 4, child: _bar(66)),
          Positioned(
            right: 6,
            bottom: 16,
            child: Container(
              width: 25,
              height: 25,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: ink, width: 1.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Logo(width: 16),
            ),
          ),
        ] else
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 41,
            child: Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: ink, width: 2.5)),
              ),
              alignment: Alignment.center,
              child: const Mic(size: 28),
            ),
          ),
      ],
    ),
  );
}

/// One dictation, over and over: the words arrive while the voice moves.
class _Dictation extends StatelessWidget {
  const _Dictation({required this.spot});
  final GlobalKey spot;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SetupBox(
          radius: 27,
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Loop(
              seconds: 7.5,
              rest: 7,
              builder: (context, time) => Written(
                'I am on my way home.',
                said: ((time - .8) / .45).floor(),
                style: const TextStyle(fontSize: 18, height: 1.3, color: ink),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: 216,
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(27)),
          child: Row(
            children: [
              const SizedBox(width: 40, child: SignIcon(Sign.close, color: Colors.white)),
              const Expanded(
                child: SizedBox(height: 32, child: DotWave(columns: 15, color: Colors.white)),
              ),
              const SizedBox(width: 8),
              Tick(key: spot, size: 40, color: lilac, mark: ink),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Promises extends StatelessWidget {
  const _Promises();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Wrap(
      spacing: 10,
      runSpacing: 12,
      children: [
        for (final (i, text) in const ['Nothing is saved', 'Nothing is sent', 'Works without internet'].indexed)
          Appear(
            order: 4 + i * 3,
            child: SetupBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Tick(size: 22, color: lilacDeep),
                    const SizedBox(width: 8),
                    Flexible(child: Text(text, style: strong.copyWith(fontSize: 15))),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// The switch to look for in Android's settings. It turns on once the finger is there.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow(this.name, {required this.spot});
  final String name;
  final GlobalKey spot;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SetupBox(
      spot: spot,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Row(
          children: [
            Expanded(child: Text(name, style: strong)),
            Later(
              delay: const Duration(milliseconds: 1500),
              builder: (context, on) => AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: easeInOut,
                width: 56,
                height: 34,
                padding: const EdgeInsets.all(5),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: on ? lilac : Colors.white,
                  border: Border.all(color: ink, width: 2.5),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Container(
                  width: 19,
                  height: 19,
                  decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Something said, before it is text.
class _Speech extends StatelessWidget {
  const _Speech();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: const Size(100, 72), painter: const _SpeechPainter()),
  );
}

class _SpeechPainter extends CustomPainter {
  const _SpeechPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      drawing('M18 0H80C92 0 98 8 98 18V38C98 50 92 56 80 56H46L22 72L26 56H18C6 56 0 50 0 38V18C0 8 6 0 18 0Z'),
      Paint()..color = lilacDeep,
    );
    final words = Paint()
      ..color = Colors.white
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(20, 21), const Offset(76, 21), words)
      ..drawLine(const Offset(20, 36), const Offset(56, 36), words);
  }

  @override
  bool shouldRepaint(_SpeechPainter old) => false;
}

/// The first real dictation, in a field that belongs to the app.
class _TryStep extends StatefulWidget {
  const _TryStep({required this.status, required this.onNext});
  final KeyboardStatus status;
  final VoidCallback onNext;

  @override
  State<_TryStep> createState() => _TryStepState();
}

class _TryStepState extends State<_TryStep> {
  final _words = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _words.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _words.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _next() {
    _focus.unfocus();
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final done = _words.text.trim().isNotEmpty;
    final open = _focus.hasFocus;
    OutlineInputBorder edge() => OutlineInputBorder(
      borderSide: const BorderSide(color: ink, width: 2.5),
      borderRadius: BorderRadius.circular(20),
    );
    return StepPage(
      heading: 'Give it a try',
      text: switch ((done, open)) {
        (true, _) => 'That’s it. When you are finished, tap ✓.',
        (_, true) when widget.status.keyboard => 'Now tap the big microphone and speak.',
        (_, true) => 'Now tap the small Wave Text bubble and speak.',
        _ => 'Tap the microphone and speak.',
      },
      pose: Pose.hear,
      talks: true,
      art: (_) => Stack(
        children: [
          TextField(
            controller: _words,
            focusNode: _focus,
            minLines: 3,
            maxLines: 5,
            style: strong.copyWith(fontSize: 21),
            decoration: InputDecoration(
              filled: true,
              fillColor: lilacSoft,
              contentPadding: const EdgeInsets.all(20),
              hintText: 'Your words appear here',
              hintMaxLines: 2,
              hintStyle: body.copyWith(fontSize: 18),
              enabledBorder: edge(),
              focusedBorder: edge(),
            ),
          ),
          // Tapping it opens the field, and with it the real microphone.
          if (!open && !done)
            const Positioned(
              right: 16,
              bottom: 16,
              child: IgnorePointer(child: ExcludeSemantics(child: Mic(size: 44))),
            ),
        ],
      ),
      button: 'Next',
      onPressed: done ? _next : null,
    );
  }
}
