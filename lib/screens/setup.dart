import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../keyboard.dart';
import '../motion.dart';
import '../style.dart';
import 'demo.dart';
import 'welcome.dart';

enum _Step { welcome, intro, language, way, demo, privacy, allow, pick, microphone, tryIt, ready }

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
    child: _step == _Step.welcome
        ? WelcomePage(onStart: _next)
        : AnnotatedRegion(
            // The welcome page before it has light icons.
            value: SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            ),
            child: Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    _Progress(
                      value: _step.index / _Step.ready.index,
                      onBack: _back,
                      action: switch (_step) {
                        _Step.tryIt => TextButton(onPressed: _next, child: const Text('Skip')),
                        _ when widget.onClose != null => TextButton(
                          onPressed: widget.onClose,
                          child: const Text('Close'),
                        ),
                        _ => null,
                      },
                    ),
                    Expanded(
                      child: KeyedSubtree(key: ValueKey(_step), child: _page()),
                    ),
                  ],
                ),
              ),
            ),
          ),
  );

  Widget _page() => switch (_step) {
    _Step.welcome || _Step.intro => StepPage(
      heading: 'Say it once',
      text: 'Your words appear in the text field while you are still talking, in every app you write in.',
      art: const _VoiceCard(),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.language => StepPage(
      heading: 'Which language do you speak?',
      text: 'You can change it at any time. Both are already on this phone.',
      art: Column(
        children: [
          for (final language in _status.languages)
            LanguageCard(
              name: language.name,
              ownName: language.ownName,
              chosen: language.code == _status.language.code,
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
      art: Column(
        children: [
          _WayCard(
            icon: const _MiniBubble(),
            name: 'Floating bubble',
            text: 'Keep your own keyboard. A small microphone appears beside it.',
            chosen: _way == Way.bubble,
            onTap: () => setState(() => _way = Way.bubble),
          ),
          _WayCard(
            icon: const _MiniKeyboard(),
            name: 'Voice keyboard',
            text: 'One big microphone takes the place of your keyboard.',
            chosen: _way == Way.keyboard,
            onTap: () => setState(() => _way = Way.keyboard),
          ),
        ],
      ),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.demo => StepPage(
      heading: 'How it works',
      art: Demo(way: _way, language: _status.language),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.privacy => StepPage(
      heading: 'Your voice stays here',
      text: 'Everything happens on this phone.',
      art: const _Promises(),
      button: 'Next',
      onPressed: _next,
    ),
    _Step.allow || _Step.pick || _Step.microphone => _PermissionPage(model: widget.model, way: _way, step: _step),
    _Step.tryIt => _TryStep(status: _status, onNext: _next),
    _Step.ready => StepPage(
      heading: 'You’re all set',
      art: _Ready(keyboard: _status.keyboard),
      button: 'Finish',
      onPressed: _finish,
    ),
  };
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
        child: _PermissionPage(model: widget.model, way: widget.way, step: _step),
      ),
    ),
  );
}

class _PermissionPage extends StatelessWidget {
  const _PermissionPage({required this.model, required this.way, required this.step});
  final KeyboardModel model;
  final Way way;
  final _Step step;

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
      text: 'It listens only after you tap the microphone, and stops when you tap ✓ or ✕.',
      art: const _Listening(),
      button: 'Allow microphone',
      onPressed: model.allowMicrophone,
    ),
    (_Step.pick, _) => StepPage(
      heading: 'Make it your keyboard',
      text: 'Choose Floating Voice from the list. You can switch back to your other keyboard at any time.',
      art: const _PickArt(),
      button: 'Choose keyboard',
      onPressed: model.chooseKeyboard,
    ),
    (_, Way.keyboard) => StepPage(
      heading: 'Turn on the keyboard',
      text:
          'Android warns that a keyboard could collect what you type. '
          'This one has no internet access and keeps nothing.',
      art: const _Guide([
        ('Find Floating Voice in the list', _Drawn('Floating Voice')),
        ('Switch it on', _Drawn('Floating Voice', turnsOn: true)),
        ('Come back here', null),
      ]),
      button: 'Open Android settings',
      onPressed: model.openKeyboardSettings,
    ),
    _ => StepPage(
      heading: 'Allow the bubble',
      text: 'It needs Android’s Accessibility permission to appear beside your keyboard and type for you.',
      art: const _Guide([
        ('Open Floating Voice bubble in the list', _Drawn('Floating Voice bubble')),
        ('Switch it on', _Drawn('Use Floating Voice bubble', turnsOn: true)),
        ('Leave the shortcut off and come back here', null),
      ]),
      button: model.status!.bubbleAllowed ? 'Turn on' : 'Continue',
      onPressed: () => _allowBubble(context),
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
        Semantics(header: true, child: const Text('What the bubble can see', style: title)),
        const SizedBox(height: 16),
        const Text(
          'The bubble uses Android\'s Accessibility permission. With it, Android tells Floating Voice when you are in '
          'a text field, what kind of field it is and where the cursor is, and lets it type the words you speak.\n\n'
          'It reads only the few characters next to the cursor, and never the rest of the screen or password fields. '
          'Nothing is saved or sent anywhere.\n\n'
          'You can turn it off in the app at any time.',
          style: body,
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Agree and open settings')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Not now')),
      ],
    ),
  );
}

/// Heading, explanation, one picture and one button. The parts arrive one after another.
class StepPage extends StatelessWidget {
  const StepPage({
    super.key,
    required this.heading,
    this.text,
    required this.art,
    required this.button,
    required this.onPressed,
  });
  final String heading;
  final String? text;
  final Widget art;
  final String button;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Appear(
                    child: Semantics(header: true, child: Text(heading, style: title)),
                  ),
                  if (text != null) ...[const SizedBox(height: 10), Appear(order: 1, child: Text(text!, style: body))],
                  const SizedBox(height: 24),
                  Appear(
                    order: 2,
                    child: Center(
                      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: art),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
              FilledButton(onPressed: onPressed, child: Text(button)),
            ],
          ),
        ),
      ),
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
          icon: const Icon(Icons.arrow_back, color: ink),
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

/// Black card with a moving voice that turns into a line of text.
class _VoiceCard extends StatelessWidget {
  const _VoiceCard();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      height: 300,
      decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        children: [
          const Expanded(
            child: SizedBox(
              width: double.infinity,
              child: DotWave(columns: 25, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          MediaQuery.withNoTextScaling(
            child: SizedBox(
              height: 34,
              child: Loop(
                seconds: 7,
                rest: 5,
                builder: (context, time) {
                  const words = ['Talk,', 'and', 'it', 'is', 'written.'];
                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        for (var i = 0; i < words.length; i++)
                          AnimatedOpacity(
                            opacity: time > .6 + i * .45 && time < 6.4 ? 1 : 0,
                            duration: const Duration(milliseconds: 250),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: Text(
                                words[i],
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: 25,
                                  height: 1.2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _WayCard extends StatelessWidget {
  const _WayCard({
    required this.icon,
    required this.name,
    required this.text,
    required this.chosen,
    required this.onTap,
  });
  final Widget icon;
  final String name;
  final String text;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    child: RowCard(
      color: chosen ? ink : card,
      edge: chosen ? ink : line,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              ExcludeSemantics(child: SizedBox(width: 72, height: 88, child: icon)),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(fontFamily: 'serif', fontSize: 21, color: chosen ? Colors.white : ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: TextStyle(fontSize: 15, height: 1.4, color: chosen ? const Color(0xFFCFCFCF) : muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _MiniPhone extends StatelessWidget {
  const _MiniPhone({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFF8A8A8A), width: 1.5),
      borderRadius: BorderRadius.circular(12),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(children: children),
  );
}

class _Mic extends StatelessWidget {
  const _Mic(this.size);
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
    child: Icon(Icons.mic_none, size: size * .6, color: Colors.white),
  );
}

class _MiniBubble extends StatelessWidget {
  const _MiniBubble();

  @override
  Widget build(BuildContext context) => _MiniPhone(
    children: [
      Positioned(
        left: 5,
        right: 5,
        bottom: 5,
        child: Column(
          children: [
            for (var row = 0; row < 3; row++)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 7 - row; i++)
                      Container(
                        width: 6,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD2D2D2),
                          borderRadius: BorderRadius.circular(1.5),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      const Positioned(right: 6, top: 22, child: _Mic(22)),
    ],
  );
}

class _MiniKeyboard extends StatelessWidget {
  const _MiniKeyboard();

  @override
  Widget build(BuildContext context) => const _MiniPhone(
    children: [
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: 46,
        child: ColoredBox(
          color: Color(0xFFE2E2E2),
          child: Center(child: _Mic(32)),
        ),
      ),
    ],
  );
}

class _Promises extends StatelessWidget {
  const _Promises();

  static const _points = [
    (Icons.wifi_off, 'No internet', 'The app cannot go online at all.'),
    (Icons.touch_app_outlined, 'Only when you tap', 'It stops at ✓, ✕ or after 60 seconds.'),
    (Icons.delete_outline, 'Nothing is kept', 'No recordings, no text, no history.'),
    (Icons.lock_outline, 'Passwords are off limits', 'Voice is turned off in those fields.'),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, (icon, heading, text)) in _points.indexed)
        Appear(
          order: 3 + i * 2,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: ink),
                      ),
                      Text(text, style: body),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Numbered things to do in Android's settings, each with a drawing of what to look for.
class _Guide extends StatelessWidget {
  const _Guide(this.steps);
  final List<(String, Widget?)> steps;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, (text, drawing)) in steps.indexed)
        Appear(
          order: 3 + i * 5,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: ink,
                  child: MediaQuery.withNoTextScaling(
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(text, style: const TextStyle(fontSize: 16, height: 1.4, color: ink)),
                      ),
                      if (drawing != null) ...[const SizedBox(height: 10), ExcludeSemantics(child: drawing)],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// A row as Android's settings draw it.
class _Drawn extends StatelessWidget {
  const _Drawn(this.name, {this.turnsOn = false});
  final String name;
  final bool turnsOn;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: card,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        if (!turnsOn) ...[const _Mic(26), const SizedBox(width: 12)],
        Expanded(
          child: Text(name, style: const TextStyle(fontSize: 15, color: ink)),
        ),
        if (turnsOn)
          Later(
            delay: const Duration(milliseconds: 1500),
            builder: (context, on) => _DrawnSwitch(on: on),
          )
        else
          const Icon(Icons.chevron_right, color: muted),
      ],
    ),
  );
}

class _DrawnSwitch extends StatelessWidget {
  const _DrawnSwitch({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 240),
    curve: easeInOut,
    width: 46,
    height: 26,
    padding: const EdgeInsets.all(4),
    alignment: on ? Alignment.centerRight : Alignment.centerLeft,
    decoration: BoxDecoration(color: on ? ink : const Color(0xFFBDBDBD), borderRadius: BorderRadius.circular(13)),
    child: Container(
      width: 18,
      height: 18,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
    ),
  );
}

class _PickArt extends StatelessWidget {
  const _PickArt();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Later(
      delay: const Duration(milliseconds: 1300),
      builder: (context, picked) => Column(
        children: [
          for (final (name, on) in [('Your other keyboard', !picked), ('Floating Voice', picked)])
            RowCard(
              color: on ? ink : card,
              edge: on ? ink : line,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(name, style: TextStyle(fontSize: 17, color: on ? Colors.white : ink)),
                    ),
                    Icon(
                      on ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: on ? Colors.white : const Color(0xFF8A8A8A),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// The microphone with a voice on both sides.
class _Listening extends StatelessWidget {
  const _Listening();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 220,
    child: Row(
      children: [
        Expanded(
          child: SizedBox(height: 110, child: DotWave(columns: 9, color: Color(0xFF8A8A8A))),
        ),
        SizedBox(width: 16),
        Burst(child: _Mic(112)),
        SizedBox(width: 16),
        Expanded(
          child: SizedBox(height: 110, child: DotWave(columns: 9, color: Color(0xFF8A8A8A))),
        ),
      ],
    ),
  );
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
    final coach = switch ((done, _focus.hasFocus)) {
      (true, _) => 'That’s it. When you are finished, tap ✓.',
      (_, true) when widget.status.keyboard => 'Now tap the big microphone and speak',
      (_, true) => 'Now tap the small round microphone and speak',
      _ => 'Tap the box to begin',
    };
    return StepPage(
      heading: 'Give it a try',
      art: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _words,
            focusNode: _focus,
            minLines: 3,
            maxLines: 5,
            style: const TextStyle(fontSize: 18, height: 1.5),
            decoration: InputDecoration(
              filled: true,
              fillColor: card,
              contentPadding: const EdgeInsets.all(18),
              hintText: 'Try saying “${sample(widget.status.language)}”',
              hintMaxLines: 3,
              hintStyle: body.copyWith(fontSize: 18),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: Color(0xFF8A8A8A)),
                borderRadius: BorderRadius.circular(16),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: ink, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (now, before) => Stack(children: [...before, ?now]),
              child: Text(
                coach,
                key: ValueKey(coach),
                style: const TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w500, color: ink),
              ),
            ),
          ),
        ],
      ),
      button: 'Next',
      onPressed: done ? _next : null,
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({required this.keyboard});
  final bool keyboard;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Burst(child: DotRing(filled: 36, icon: Icons.check, size: 220)),
      const SizedBox(height: 28),
      for (final (i, text) in [
        if (keyboard) ...[
          'Tap a text field in any app and the voice keyboard opens.',
          'To type letters, tap Other keyboard on it.',
        ] else ...[
          'You won’t see the bubble right away.',
          'It appears when you tap a text field in any app, and leaves when you are done.',
        ],
      ].indexed)
        Appear(
          order: 6 + i * 5,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, height: 1.5, color: ink),
            ),
          ),
        ),
    ],
  );
}
