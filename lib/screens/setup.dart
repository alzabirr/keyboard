import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../keyboard.dart';
import '../motion.dart';
import 'allow.dart';
import 'ask.dart';
import 'how.dart';
import 'language.dart';
import 'ready.dart';
import 'voice.dart';
import 'way.dart';
import 'welcome.dart';

enum _Step { welcome, voice, bubble, demo, language, allow, turnOn, consent, microphone, way, enable, pick, ready }

/// First run. Permission steps follow the real state of the phone and are skipped when already given.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.model, this.onClose});
  final KeyboardModel model;

  /// Set when someone looks at the introduction again from Settings.
  final VoidCallback? onClose;

  /// Android may have closed the app while its settings were open. Setup then goes on from there.
  static bool begun(KeyboardStatus status) => status.bubble || status.enabled;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  _Step _step = _Step.welcome;

  /// The way between the first pages takes its time.
  bool _soft = false;
  Way _way = Way.bubble;

  /// The way to talk is settled. What it still needs is asked for now, even if it was refused before.
  bool _chosen = false;

  KeyboardStatus get _status => widget.model.status!;

  @override
  void initState() {
    super.initState();
    if (_status.keyboard) _way = Way.keyboard;
    if (widget.onClose == null && SetupScreen.begun(_status)) {
      _way = _status.enabled ? Way.keyboard : Way.bubble;
      _step = _skip(switch (_status) {
        KeyboardStatus(microphone: false) => _Step.microphone,
        KeyboardStatus(enabled: true) => _Step.enable,
        _ => _Step.way,
      });
    }
    widget.model.addListener(_update);
  }

  @override
  void dispose() {
    widget.model.removeListener(_update);
    super.dispose();
  }

  void _update() => setState(() => _step = _skip(_step));

  bool _needed(_Step step) => switch (step) {
    _Step.allow => _asksBubble && _missing(_status, Way.bubble).contains(step),
    // Without the first permission the second one is of no use.
    _Step.turnOn || _Step.consent => _asksBubble && _status.overlay && _missing(_status, Way.bubble).contains(step),
    _Step.way => !_chosen,
    _Step.microphone => !_status.microphone,
    _Step.enable => _way == Way.keyboard && !_status.enabled,
    // Android lists only keyboards that are turned on.
    _Step.pick => _way == Way.keyboard && _status.enabled && !_status.selected,
    _ => true,
  };

  /// Before the choice everyone is asked. After it only those who want the bubble.
  bool get _asksBubble => !_chosen || _way == Way.bubble;

  _Step _skip(_Step step) {
    while (!_needed(step)) {
      step = _Step.values[step.index + 1];
    }
    return step;
  }

  /// There is no way back to a page that is done.
  void _next() => setState(() {
    _soft = _introduces;
    _step = _skip(_Step.values[_step.index + 1]);
  });

  void _choose() => setState(() {
    _chosen = true;
    _soft = false;
    _step = _skip(_Step.allow);
  });

  /// The pages that only show what the app does.
  bool get _introduces => _step.index < _Step.language.index;

  /// How far setup is.
  double get _value => (_step.index - _Step.demo.index) / (_Step.ready.index - _Step.demo.index);

  void _swipe(DragEndDetails drag) {
    if ((drag.primaryVelocity ?? 0) < -200) _next();
  }

  Future<void> _finish() async {
    final close = widget.onClose;
    if (close != null) return close();
    await widget.model.finishSetup();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: (_step == _Step.welcome ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
    child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: still(context) ? Duration.zero : _Turn.soft,
            switchInCurve: Curves.easeInOut,
            switchOutCurve: Curves.easeInOut,
            layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
            // Without different keys the photo would be gone at once instead of fading.
            child: _step == _Step.welcome
                ? const WelcomePhoto(key: ValueKey(true))
                : const SizedBox(key: ValueKey(false)),
          ),
          SafeArea(
            child: GestureDetector(
              onHorizontalDragEnd: _introduces ? _swipe : null,
              child: _Turn(
                gentle: _soft,
                child: KeyedSubtree(key: ValueKey(_step), child: _page()),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _page() => switch (_step) {
    _Step.welcome => WelcomePage(onPressed: _next),
    _Step.voice => VoicePage(onPressed: _next),
    _Step.bubble => BubblePage(onPressed: _next),
    _Step.demo => HowPage(onPressed: _next),
    _Step.language => LanguagePage(model: widget.model, progress: _value, onNext: _next, onClose: widget.onClose),
    _Step.way => WayPage(
      way: _way,
      progress: _value,
      onChanged: (way) => setState(() => _way = way),
      onNext: _choose,
      onClose: widget.onClose,
    ),
    _Step.allow || _Step.consent || _Step.turnOn || _Step.microphone || _Step.enable || _Step.pick => _PermissionPage(
      model: widget.model,
      step: _step,
      progress: _value,
      onClose: widget.onClose,
      onNext: _next,
      onRefuse: () => setState(() => _step = _Step.turnOn),
      onSkip: _next,
    ),
    _Step.ready => ReadyPage(ready: _status.ready, onFinish: _finish),
  };
}

/// Lets the page before slide away while the next one arrives.
class _Turn extends StatelessWidget {
  const _Turn({required this.gentle, required this.child});

  /// Only fades, slowly, and lets the page before go first.
  final bool gentle;
  final Widget child;

  static const soft = Duration(milliseconds: 650);

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: still(context) ? Duration.zero : (gentle ? soft : const Duration(milliseconds: 320)),
    reverseDuration: still(context) ? Duration.zero : const Duration(milliseconds: 170),
    switchInCurve: gentle ? const Interval(.25, 1, curve: Curves.easeInOut) : easeOut,
    switchOutCurve: Curves.easeIn,
    layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
    transitionBuilder: (child, shown) => AnimatedBuilder(
      animation: shown,
      builder: (context, child) {
        final leaving = shown.status == AnimationStatus.reverse;
        return IgnorePointer(
          // A second tap must not count for the page that is already leaving.
          ignoring: leaving,
          child: FractionalTranslation(
            translation: Offset(leaving && !gentle ? (shown.value - 1) * .3 : 0, 0),
            child: child,
          ),
        );
      },
      child: FadeTransition(opacity: shown, child: child),
    ),
    child: child,
  );
}

/// What Android still has to allow for one way to talk, in order.
List<_Step> _missing(KeyboardStatus status, Way way) => [
  if (way == Way.bubble && !status.bubble) ...[
    // With both permissions only the switch is off.
    if (!status.overlay || status.bubbleAllowed) _Step.allow,
    if (!status.bubbleAllowed) ...[_Step.turnOn, _Step.consent],
  ],
  if (way == Way.keyboard && !status.enabled) _Step.enable,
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
    if (missing.contains(_step)) return setState(() {});
    if (missing.isNotEmpty) return setState(() => _step = missing.first);
    widget.model.removeListener(_update);
    _close();
  }

  void _close() => Navigator.of(context).pop();

  void _back() => _step == _Step.consent ? setState(() => _step = _Step.turnOn) : _close();

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step != _Step.consent,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _back();
    },
    child: Scaffold(
      body: SafeArea(
        child: _Turn(
          gentle: false,
          child: KeyedSubtree(
            key: ValueKey(_step),
            child: _PermissionPage(
              model: widget.model,
              step: _step,
              onBack: _back,
              onRefuse: _back,
              onNext: () => setState(() => _step = _Step.consent),
              onSkip: _close,
            ),
          ),
        ),
      ),
    ),
  );
}

class _PermissionPage extends StatelessWidget {
  const _PermissionPage({
    required this.model,
    required this.step,
    this.progress,
    this.onBack,
    this.onClose,
    required this.onNext,
    required this.onRefuse,
    required this.onSkip,
  });
  final KeyboardModel model;
  final _Step step;
  final double? progress;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final VoidCallback onNext;

  /// From the explanation to the page before it.
  final VoidCallback onRefuse;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => switch (step) {
    _Step.consent => ConsentPage(onAgree: model.openBubbleSettings, onRefuse: onRefuse),
    _Step.turnOn => TurnOnPage(progress: progress, onBack: onBack, onClose: onClose, onPressed: onNext),
    _Step.microphone => AskPage(
      progress: progress,
      onBack: onBack,
      onClose: onClose,
      title: 'Let it hear you',
      label: 'When Android asks, choose While using the app.',
      sheet: AskSheet.microphone,
      button: 'Allow microphone',
      onPressed: model.allowMicrophone,
      onSkip: onSkip,
    ),
    _Step.enable => AskPage(
      progress: progress,
      onBack: onBack,
      onClose: onClose,
      title: 'Turn on the keyboard',
      label: 'Turn on Wave Text in the list, then tap OK.',
      sheet: AskSheet.enable,
      button: 'Open settings',
      onPressed: model.openKeyboardSettings,
      onSkip: onSkip,
    ),
    _Step.pick => AskPage(
      progress: progress,
      onBack: onBack,
      onClose: onClose,
      title: 'Make it your keyboard',
      label: 'Choose Wave Text in the list.',
      sheet: AskSheet.pick,
      button: 'Choose keyboard',
      onPressed: model.chooseKeyboard,
      onSkip: onSkip,
    ),
    _ => AppearPage(
      progress: progress,
      onBack: onBack,
      onClose: onClose,
      onOpen: model.openOverlaySettings,
      // Everything is allowed, so only the switch is off.
      onTurnOn: model.status!.overlay ? () => model.switchBubble(true) : null,
    ),
  };
}
