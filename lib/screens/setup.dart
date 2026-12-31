import 'package:material_ui/material_ui.dart';

import '../keyboard.dart';
import '../style.dart';

enum Way { keyboard, bubble }

/// First run: welcome, choose a way to talk, then its steps.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.model});
  final KeyboardModel model;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool _started = false;
  Way? _way;

  @override
  void initState() {
    super.initState();
    // Someone who already turned something on is not new here.
    final status = widget.model.status!;
    if (status.bubble) {
      _way = Way.bubble;
    } else if (status.enabled) {
      _way = Way.keyboard;
    }
    _started = _way != null;
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) {
      return _Page(
        filled: 0,
        icon: Icons.mic_none,
        heading: 'Talk instead of typing',
        text: 'Tap any text field, speak, and your words appear. It works offline, on this phone.',
        button: 'Set up',
        onPressed: () => setState(() => _started = true),
      );
    }
    final way = _way;
    if (way == null) {
      return _Choose(onWay: (way) => setState(() => _way = way), onBack: () => setState(() => _started = false));
    }
    return WaySteps(model: widget.model, way: way, onBack: () => setState(() => _way = null));
  }
}

/// What Android still needs before a switch in Home or Settings can turn on. Closes by itself.
class AddWayScreen extends StatefulWidget {
  const AddWayScreen({super.key, required this.model, required this.way});
  final KeyboardModel model;
  final Way way;

  @override
  State<AddWayScreen> createState() => _AddWayScreenState();
}

class _AddWayScreenState extends State<AddWayScreen> {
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
    final status = widget.model.status!;
    final on = widget.way == Way.keyboard ? status.keyboard : status.bubble;
    if (on && status.microphone) {
      widget.model.removeListener(_update);
      Navigator.of(context).pop();
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) =>
      WaySteps(model: widget.model, way: widget.way, numbered: false, onBack: () => Navigator.of(context).pop());
}

/// The unfinished step of one way. Moves on by itself when the phone reports the change.
class WaySteps extends StatelessWidget {
  const WaySteps({super.key, required this.model, required this.way, required this.onBack, this.numbered = true});
  final KeyboardModel model;
  final Way way;
  final VoidCallback onBack;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    final status = model.status!;
    final steps = way == Way.keyboard ? 3 : 2;
    final step = switch (way) {
      Way.keyboard when !status.enabled => 1,
      Way.keyboard when !status.selected => 2,
      Way.bubble when !status.bubble => 1,
      _ => steps,
    };
    final filled = 36 * (step - 1) ~/ steps;
    final label = numbered ? 'Step $step of $steps' : null;
    if (step == steps) {
      return _Page(
        step: label,
        filled: filled,
        icon: Icons.mic_none,
        heading: 'Allow the microphone',
        text: 'It listens only after you tap the microphone, and stops when you tap ✓ or ✕.',
        button: 'Allow microphone',
        onPressed: model.allowMicrophone,
        onBack: onBack,
      );
    }
    if (way == Way.bubble) {
      return _Page(
        step: label,
        filled: filled,
        icon: Icons.bubble_chart_outlined,
        heading: 'Allow the bubble',
        text:
            'The bubble uses Android\'s Accessibility permission. With it, Android tells Floating Voice when you are in '
            'a text field, what kind of field it is and where the cursor is, and lets it type the words you speak. '
            'It reads only the few characters next to the cursor, and never the rest of the screen or password fields. '
            'Nothing is saved or sent anywhere.\n\n'
            'In the list, open Floating Voice bubble and switch it on. You can turn it off here at any time.',
        button: 'Agree and open settings',
        backLabel: 'Not now',
        onPressed: model.openBubbleSettings,
        onBack: onBack,
      );
    }
    if (step == 1) {
      return _Page(
        step: label,
        filled: filled,
        icon: Icons.keyboard_outlined,
        heading: 'Turn on the keyboard',
        text:
            'In the list, switch on Floating Voice. Android warns that a keyboard could collect what you type. '
            'This one has no internet access and keeps nothing.',
        button: 'Open Android settings',
        onPressed: model.openKeyboardSettings,
        onBack: onBack,
      );
    }
    return _Page(
      step: label,
      filled: filled,
      icon: Icons.touch_app_outlined,
      heading: 'Make it your keyboard',
      text: 'Choose Floating Voice from the list. You can switch back to your other keyboard at any time.',
      button: 'Choose keyboard',
      onPressed: model.chooseKeyboard,
      onBack: onBack,
    );
  }
}

class _Choose extends StatelessWidget {
  const _Choose({required this.onWay, required this.onBack});
  final ValueChanged<Way> onWay;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) onBack();
    },
    child: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
          children: [
            Semantics(header: true, child: const Text('How do you want to talk?', style: title)),
            const SizedBox(height: 12),
            const Text('You can add the other one later.', style: body),
            const SizedBox(height: 32),
            _WayCard(
              icon: Icons.bubble_chart_outlined,
              name: 'Floating bubble',
              text: 'Keep your own keyboard. A small microphone appears when you tap a text field.',
              onTap: () => onWay(Way.bubble),
            ),
            const SizedBox(height: 16),
            _WayCard(
              icon: Icons.keyboard_outlined,
              name: 'Voice keyboard',
              text: 'A keyboard with only a microphone, in place of your own.',
              onTap: () => onWay(Way.keyboard),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WayCard extends StatelessWidget {
  const _WayCard({required this.icon, required this.name, required this.text, required this.onTap});
  final IconData icon;
  final String name;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: card,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: line),
      borderRadius: BorderRadius.circular(10),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(radius: 28, backgroundColor: ink, foregroundColor: Colors.white, child: Icon(icon)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: ink),
                  ),
                  const SizedBox(height: 4),
                  Text(text, style: body),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Page extends StatelessWidget {
  const _Page({
    this.step,
    required this.filled,
    required this.icon,
    required this.heading,
    required this.text,
    required this.button,
    required this.onPressed,
    this.onBack,
    this.backLabel = 'Back',
  });

  final String? step;
  final int filled;
  final IconData icon;
  final String heading;
  final String text;
  final String button;
  final VoidCallback onPressed;
  final VoidCallback? onBack;
  final String backLabel;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: onBack == null,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) onBack?.call();
    },
    child: Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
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
                        SizedBox(
                          height: 48,
                          child: step == null
                              ? null
                              : Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(step!, style: body),
                                ),
                        ),
                        const SizedBox(height: 40),
                        Center(
                          child: DotRing(filled: filled, icon: icon),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        Semantics(header: true, child: Text(heading, style: title)),
                        const SizedBox(height: 12),
                        Text(text, style: body),
                        const SizedBox(height: 32),
                        FilledButton(onPressed: onPressed, child: Text(button)),
                        SizedBox(
                          height: 56,
                          width: double.infinity,
                          child: onBack == null ? null : TextButton(onPressed: onBack, child: Text(backLabel)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
