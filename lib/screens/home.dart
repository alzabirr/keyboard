import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../keyboard.dart';
import '../motion.dart';
import '../style.dart';
import 'demo.dart';
import 'setup.dart';
import 'step.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.model});
  final KeyboardModel model;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    widget.model.page.addListener(_openPage);
    _openPage();
  }

  @override
  void dispose() {
    widget.model.page.removeListener(_openPage);
    super.dispose();
  }

  void _openPage() {
    if (widget.model.page.value != 'languages') return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() => _tab = 1);
      widget.model.page.value = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      centerTitle: false,
      titleSpacing: 24,
      title: _tab == 0
          ? Semantics(
              label: 'Wave Text',
              child: Logo(width: 46, color: context.shade.ink),
            )
          : Text(_NavBar.tabs[_tab].$2, style: context.shade.heading.copyWith(fontSize: 25)),
    ),
    body: switch (_tab) {
      0 => _Home(model: widget.model),
      1 => LanguageList(model: widget.model),
      _ => _Settings(model: widget.model),
    },
    bottomNavigationBar: _NavBar(selected: _tab, onSelected: (i) => setState(() => _tab = i)),
  );
}

/// Three icons in a line. A single pill slides to the page you open and shows its name.
class _NavBar extends StatefulWidget {
  const _NavBar({required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  static const tabs = [(Sign.house, 'Home'), (Sign.globe, 'Language'), (Sign.sliders, 'Settings')];

  @override
  State<_NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<_NavBar> with SingleTickerProviderStateMixin {
  static const _tabs = _NavBar.tabs;
  static const _label = TextStyle(fontSize: 16.5, height: 1.2, fontWeight: FontWeight.w600);

  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);

  /// How open each tab was when the last change began, so a quick second tap goes on from there.
  late List<double> _from = _only(widget.selected);

  List<double> _only(int tab) => [for (var i = 0; i < _tabs.length; i++) i == tab ? 1 : 0];

  List<double> get _open {
    final to = _only(widget.selected);
    final t = const Cubic(.3, 0, .1, 1).transform(_controller.value);
    return [for (var i = 0; i < _tabs.length; i++) _from[i] + (to[i] - _from[i]) * t];
  }

  void _select(int tab) {
    if (tab == widget.selected) return;
    _from = _open;
    if (still(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
    widget.onSelected(tab);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final side = MediaQuery.sizeOf(context).width < 360 ? 16.0 : 36.0;
    return SafeArea(
      top: false,
      // A bar cannot grow with the text as a page can.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Center(
          heightFactor: 1,
          child: Container(
            height: 62,
            constraints: const BoxConstraints(maxWidth: 400),
            margin: EdgeInsets.fromLTRB(side, 8, side, 14),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: context.shade.page,
              border: Border.all(color: context.shade.edge, width: 2.2),
              borderRadius: BorderRadius.circular(31),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final names = [for (final (_, name) in _tabs) _nameWidth(context, name)];
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => _bar(context, box.maxWidth, names),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, double width, List<double> names) {
    final open = _open;
    // Where everything is while a tab is open, mixed by how open each one is.
    final left = List.filled(_tabs.length, 0.0), wide = List.filled(_tabs.length, 0.0);
    var pillLeft = 0.0, pillWidth = 0.0;
    for (var o = 0; o < _tabs.length; o++) {
      final big = names[o] + 69, small = (width - big) / (_tabs.length - 1);
      var x = 0.0;
      for (var i = 0; i < _tabs.length; i++) {
        final w = i == o ? big : small;
        left[i] += open[o] * x;
        wide[i] += open[o] * w;
        x += w;
      }
      pillLeft += open[o] * small * o;
      pillWidth += open[o] * big;
    }
    // Drawn twice: dark icons on the bar, and light ones that are only seen inside the pill.
    Widget icons(Color color, {required bool withNames}) => Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (i, (icon, name)) in _tabs.indexed)
          Positioned(
            left: left[i] + wide[i] / 2 - 12 - open[i] * (names[i] + 9) / 2,
            top: 0,
            bottom: 0,
            child: Row(
              children: [
                SignIcon(icon, size: 24, color: color),
                if (withNames && open[i] > 0) ...[
                  const SizedBox(width: 9),
                  Opacity(
                    opacity: open[i],
                    child: Text(name, softWrap: false, style: _label.copyWith(color: color)),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
    return Stack(
      children: [
        Positioned.fill(child: ExcludeSemantics(child: icons(context.shade.ink, withNames: false))),
        Positioned(
          left: pillLeft,
          width: pillWidth,
          top: 0,
          bottom: 0,
          child: ExcludeSemantics(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: context.shade.ink, borderRadius: BorderRadius.circular(25)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -pillLeft,
                    width: width,
                    top: 0,
                    bottom: 0,
                    child: icons(context.shade.mark, withNames: true),
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final (i, (_, name)) in _tabs.indexed)
          Positioned(left: left[i], width: wide[i], top: 0, bottom: 0, child: _touch(i, name)),
      ],
    );
  }

  Widget _touch(int i, String name) => Semantics(
    container: true,
    button: true,
    selected: i == widget.selected,
    label: name,
    child: Tooltip(
      message: name,
      excludeFromSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          // The pill is the answer to a tap. A splash on top of it only flickers.
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused) ? const Color(0x33888888) : Colors.transparent,
          ),
          onTap: () => _select(i),
        ),
      ),
    ),
  );

  double _nameWidth(BuildContext context, String name) {
    final text = TextPainter(
      text: TextSpan(text: name, style: DefaultTextStyle.of(context).style.merge(_label)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = text.width;
    text.dispose();
    return width.ceilToDouble();
  }
}

void _open(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// One tap when Android already allows it. Otherwise shows what is missing.
void _turnOn(BuildContext context, KeyboardModel model, Way way) {
  final status = model.status!;
  if (way == Way.bubble && status.bubbleAllowed && status.overlay) {
    model.switchBubble(true);
  } else if (way == Way.keyboard && status.enabled) {
    model.chooseKeyboard();
  } else {
    _open(
      context,
      Theme(
        data: lightTheme,
        child: AddWayScreen(model: model, way: way),
      ),
    );
  }
}

/// Can I talk now?
(String, String) _answer(KeyboardStatus status) => switch (status) {
  KeyboardStatus(microphone: false) => ('I can’t hear you', 'The microphone is off.'),
  KeyboardStatus(ready: true) => ('Ready when you are', 'Tap a text field in any app and talk.'),
  _ => ('Turned off', 'Turn on one way to talk.'),
};

class _Home extends StatelessWidget {
  const _Home({required this.model});
  final KeyboardModel model;

  @override
  Widget build(BuildContext context) {
    final status = model.status!;
    final (button, onPressed) = switch (status) {
      KeyboardStatus(microphone: false) => ('Allow microphone', model.allowMicrophone),
      KeyboardStatus(ready: true) => ('Try it', () => _open(context, const TryScreen())),
      _ => ('Turn on the bubble', () => _turnOn(context, model, Way.bubble)),
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
      children: [
        _Hero(status: status, button: button, onPressed: onPressed),
        const SizedBox(height: 12),
        _Ways(model: model),
        Group(
          children: [
            InfoRow(
              icon: Sign.play,
              label: 'How it works',
              onTap: () => _open(context, HowScreen(status: status)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.status, required this.button, required this.onPressed});
  final KeyboardStatus status;
  final String button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final on = status.ready;
    final (head, text) = _answer(status);
    return BlackCard(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        children: [
          // The big microphone looks like a button, so it is one.
          GestureDetector(
            excludeFromSemantics: true,
            onTap: onPressed,
            child: DotRing(filled: on ? 36 : 0, live: on, icon: on ? Sign.mic : Sign.micOff, size: 200),
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              head,
              textAlign: TextAlign.center,
              style: heading.copyWith(fontSize: 29, color: Colors.white),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            textAlign: TextAlign.center,
            style: body.copyWith(color: pale),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: ink,
              shape: const StadiumBorder(),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            onPressed: onPressed,
            child: Text(button, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _Ways extends StatelessWidget {
  const _Ways({required this.model});
  final KeyboardModel model;

  @override
  Widget build(BuildContext context) {
    final status = model.status!;
    return Group(
      children: [
        _WaySwitch(
          icon: Sign.voice,
          label: 'Floating bubble',
          text: status.bubble && status.keyboard ? 'Hidden while the voice keyboard is on' : 'Beside your own keyboard',
          on: status.bubble,
          onChanged: (on) => on ? _turnOn(context, model, Way.bubble) : model.switchBubble(false),
        ),
        _WaySwitch(
          icon: Sign.keyboard,
          label: 'Voice keyboard',
          text: 'Replaces your keyboard',
          on: status.keyboard,
          // Android decides which keyboard is used, so turning off means choosing another one.
          onChanged: (on) => on ? _turnOn(context, model, Way.keyboard) : model.chooseKeyboard(),
        ),
      ],
    );
  }
}

class _WaySwitch extends StatelessWidget {
  const _WaySwitch({
    required this.icon,
    required this.label,
    required this.text,
    required this.on,
    required this.onChanged,
  });
  final Sign icon;
  final String label;
  final String text;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
    secondary: Disc(icon, size: 42, color: on ? null : context.shade.raised, mark: on ? null : context.shade.ink),
    title: Text(label, style: context.shade.strong.copyWith(fontSize: 17)),
    subtitle: Text(text, style: context.shade.body.copyWith(fontSize: 15, height: 1.35)),
    value: on,
    onChanged: onChanged,
  );
}

/// The demonstration from setup, for one way at a time.
class HowScreen extends StatefulWidget {
  const HowScreen({super.key, required this.status});
  final KeyboardStatus status;

  @override
  State<HowScreen> createState() => _HowScreenState();
}

class _HowScreenState extends State<HowScreen> {
  late Way _way = widget.status.keyboard ? Way.keyboard : Way.bubble;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('How it works')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        _WayPicker(way: _way, onChanged: (way) => setState(() => _way = way)),
        const SizedBox(height: 20),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Demo(key: ValueKey(_way), way: _way),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            const Hint(Sign.check, 'Keeps the words', dark: true),
            const Hint(Sign.close, 'Removes them'),
            if (_way == Way.bubble) const Hint(Sign.move, 'Drag the bubble to move it'),
          ],
        ),
      ],
    ),
  );
}

class _WayPicker extends StatelessWidget {
  const _WayPicker({required this.way, required this.onChanged});
  final Way way;
  final ValueChanged<Way> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: context.shade.soft, borderRadius: BorderRadius.circular(28)),
    child: Row(
      children: [
        for (final (value, name) in const [(Way.bubble, 'Bubble'), (Way.keyboard, 'Keyboard')])
          Expanded(
            child: Semantics(
              button: true,
              selected: way == value,
              inMutuallyExclusiveGroup: true,
              child: Material(
                color: way == value ? context.shade.ink : context.shade.soft,
                animationDuration: const Duration(milliseconds: 180),
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(value),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: context.shade.strong.copyWith(
                        fontSize: 17,
                        color: way == value ? context.shade.mark : context.shade.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class LanguageList extends StatefulWidget {
  const LanguageList({super.key, required this.model});
  final KeyboardModel model;

  @override
  State<LanguageList> createState() => _LanguageListState();
}

class _LanguageListState extends State<LanguageList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final status = widget.model.status!;
    final query = _query.trim().toLowerCase();
    final found = status.languages
        .where((l) => l.name.toLowerCase().contains(query) || l.ownName.toLowerCase().contains(query))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
      children: [
        // Search earns its place once the list no longer fits on a screen.
        if (status.languages.length > 8)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextField(
              decoration: const InputDecoration(labelText: 'Search', border: OutlineInputBorder()),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
        for (final language in found)
          _LanguageCard(
            name: language.name,
            chosen: language.code == status.language.code,
            wave: status.languages.length <= 3,
            onTap: () => widget.model.setLanguage(language),
          ),
        if (found.isEmpty) Text('No language with that name.', style: context.shade.body),
        for (final (icon, text) in const [
          (Sign.offline, 'Works without internet'),
          (Sign.check, 'Nothing to download'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Disc(icon, size: 40),
                const SizedBox(width: 14),
                Expanded(child: Text(text, style: context.shade.strong.copyWith(fontSize: 17))),
              ],
            ),
          ),
      ],
    );
  }
}

/// One language to choose from. The chosen one is black and its voice moves.
class _LanguageCard extends StatelessWidget {
  const _LanguageCard({required this.name, required this.chosen, required this.wave, required this.onTap});
  final String name;
  final bool chosen;
  final bool wave;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      button: true,
      selected: chosen,
      child: Material(
        color: chosen ? context.shade.card : context.shade.soft,
        animationDuration: const Duration(milliseconds: 180),
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: heading.copyWith(fontSize: 31, color: chosen ? Colors.white : context.shade.ink),
                      ),
                    ),
                    chosen
                        ? const Tick(size: 34, color: Colors.white, mark: ink)
                        : const SignIcon(Sign.circle, size: 34, color: Color(0xFF8A8A8A)),
                  ],
                ),
                Text(
                  chosen ? 'You speak this one now' : 'Tap to speak this one',
                  style: body.copyWith(color: chosen ? pale : context.shade.muted),
                ),
                if (wave)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, right: 4),
                    child: ExcludeSemantics(
                      child: SizedBox(
                        width: double.infinity,
                        height: 96,
                        child: DotWave(columns: 25, color: chosen ? Colors.white : context.shade.faint, moving: chosen),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Settings extends StatelessWidget {
  const _Settings({required this.model});
  final KeyboardModel model;

  @override
  Widget build(BuildContext context) {
    final status = model.status!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
      children: [
        Group(
          children: [
            SwitchListTile(
              contentPadding: const EdgeInsets.fromLTRB(25, 0, 16, 0),
              horizontalTitleGap: 25,
              secondary: SignIcon(Sign.moon, color: context.shade.ink),
              title: Text('Dark mode', style: context.shade.strong.copyWith(fontSize: 17, fontWeight: FontWeight.w500)),
              value: status.dark,
              onChanged: model.setDark,
            ),
          ],
        ),
        Group(
          children: [
            InfoRow(
              icon: Sign.mic,
              label: 'Microphone',
              value: status.microphone ? 'Allowed' : 'Off',
              onTap: status.microphone ? null : model.allowMicrophone,
            ),
            InfoRow(icon: Sign.keyboard, label: 'Change keyboard', onTap: model.chooseKeyboard),
            // Off in the app is not the same as off in Android.
            if (!status.bubble && status.bubbleAllowed)
              InfoRow(
                icon: Sign.person,
                label: 'Remove the bubble’s Accessibility permission',
                onTap: model.openBubbleSettings,
              ),
          ],
        ),
        Group(
          children: [
            InfoRow(icon: Sign.pen, label: 'Try it', onTap: () => _open(context, const TryScreen())),
            InfoRow(
              icon: Sign.play,
              label: 'How it works',
              onTap: () => _open(context, HowScreen(status: status)),
            ),
            InfoRow(
              icon: Sign.info,
              label: 'See the introduction again',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => Theme(
                    data: lightTheme,
                    child: SetupScreen(model: model, onClose: () => Navigator.of(context).pop()),
                  ),
                ),
              ),
            ),
          ],
        ),
        Group(
          children: [
            InfoRow(icon: Sign.lock, label: 'Privacy', onTap: () => _open(context, const PrivacyScreen())),
            InfoRow(
              icon: Sign.page,
              label: 'Licenses',
              onTap: () => showLicensePage(context: context, applicationName: 'Wave Text'),
            ),
          ],
        ),
        Text(
          'Version ${status.version}',
          textAlign: TextAlign.center,
          style: context.shade.body.copyWith(fontSize: 14),
        ),
      ],
    );
  }
}

class TryScreen extends StatelessWidget {
  const TryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Try it')),
    body: LayoutBuilder(
      builder: (context, box) {
        // Sideways, the keyboard leaves room for the field only.
        final short = box.maxHeight < 260;
        OutlineInputBorder edge(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(short ? 16 : 30),
          borderSide: BorderSide(color: color, width: 2.5),
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(24, short ? 0 : 8, 24, short ? 4 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                key: const ValueKey('field'),
                child: TextField(
                  autofocus: true,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  style: TextStyle(
                    fontSize: short ? 18 : 26,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: context.shade.ink,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: context.shade.soft,
                    enabledBorder: edge(context.shade.soft),
                    focusedBorder: edge(context.shade.ink),
                    contentPadding: EdgeInsets.all(short ? 8 : 22),
                    hintText: 'Tap here, then speak',
                    hintMaxLines: 3,
                    hintStyle: context.shade.body.copyWith(fontSize: short ? 18 : 22),
                  ),
                ),
              ),
              if (!short) ...const [
                SizedBox(height: 16),
                Wrap(
                  spacing: 24,
                  runSpacing: 10,
                  children: [
                    Hint(Sign.check, 'Keeps the words', dark: true),
                    Hint(Sign.close, 'Removes them'),
                    Hint(Sign.lock, 'Nothing here is saved'),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _points = [
    (Sign.offline, 'No internet', 'The app cannot go online at all. Speech becomes text on this phone.'),
    (Sign.mic, 'Only when you tap', 'It stops at ✓, ✕ or after 60 seconds.'),
    (Sign.bin, 'Nothing is kept', 'No recordings, no text, no history.'),
    (Sign.lock, 'Passwords are off limits', 'Voice is turned off there.'),
    (
      Sign.voice,
      'What the bubble can see',
      'Whether you are in a text field, what kind it is, the cursor, and the few characters next to it. '
          'Not the rest of your screen.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Privacy')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        BlackCard(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
          child: Column(
            children: [
              const DotRing(icon: Sign.lock, size: 200),
              const SizedBox(height: 6),
              Semantics(
                header: true,
                child: Text(
                  'Your voice stays here',
                  textAlign: TextAlign.center,
                  style: heading.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final (icon, head, text) in _points)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Disc(icon),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(head, style: context.shade.strong),
                        Text(text, style: context.shade.body.copyWith(height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
