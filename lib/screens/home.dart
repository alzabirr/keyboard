import 'package:material_ui/material_ui.dart';

import '../keyboard.dart';
import '../style.dart';
import 'setup.dart';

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
    appBar: AppBar(title: Text(const ['Floating Voice', 'Languages', 'Settings'][_tab])),
    body: switch (_tab) {
      0 => _Home(model: widget.model, openLanguages: () => setState(() => _tab = 1)),
      1 => LanguageList(model: widget.model),
      _ => _Settings(model: widget.model, openLanguages: () => setState(() => _tab = 1)),
    },
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.mic_none), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.language), label: 'Languages'),
        NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
      ],
    ),
  );
}

void _open(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// One tap when Android already allows it. Otherwise shows what is missing.
void _turnOn(BuildContext context, KeyboardModel model, Way way) {
  final status = model.status!;
  if (way == Way.bubble && status.bubbleAllowed) {
    model.switchBubble(true);
  } else if (way == Way.keyboard && status.enabled) {
    model.chooseKeyboard();
  } else {
    _open(context, AddWayScreen(model: model, way: way));
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.model, required this.openLanguages});
  final KeyboardModel model;
  final VoidCallback openLanguages;

  @override
  Widget build(BuildContext context) {
    final status = model.status!;
    final (heading, text) = switch (status) {
      KeyboardStatus(ready: true, keyboard: true) => (
        'Ready',
        'The voice keyboard opens when you tap a text field in any app',
      ),
      KeyboardStatus(ready: true) => ('Ready', 'A small microphone appears when you tap a text field in any app'),
      KeyboardStatus(microphone: false) => ('Microphone is off', 'Floating Voice needs it to hear you.'),
      _ => ('Turned off', 'Turn on the bubble or the keyboard to talk again.'),
    };
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: DotRing(filled: status.ready ? 36 : 0, icon: status.ready ? Icons.mic_none : Icons.mic_off_outlined),
        ),
        const SizedBox(height: 24),
        Text(heading, style: title, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(text, style: body, textAlign: TextAlign.center),
        const SizedBox(height: 32),
        InfoRow(label: 'Language', value: status.language.ownName, onTap: openLanguages),
        if (!status.bubble)
          InfoRow(
            label: 'Floating bubble',
            value: 'Off. Tap to turn on.',
            onTap: () => _turnOn(context, model, Way.bubble),
          ),
        if (!status.keyboard)
          InfoRow(
            label: 'Voice keyboard',
            value: 'Off. Tap to turn on.',
            onTap: () => _turnOn(context, model, Way.keyboard),
          ),
        const SizedBox(height: 12),
        if (!status.microphone)
          FilledButton(onPressed: model.allowMicrophone, child: const Text('Allow microphone'))
        else if (status.ready)
          FilledButton(onPressed: () => _open(context, const TryScreen()), child: const Text('Try it')),
      ],
    );
  }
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
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        const Text('All on this phone. Nothing to download.', style: body),
        // Search earns its place once the list no longer fits on a screen.
        if (status.languages.length > 8)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: TextField(
              decoration: const InputDecoration(labelText: 'Search', border: OutlineInputBorder()),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
        const SizedBox(height: 16),
        for (final language in found)
          Semantics(
            selected: language.code == status.language.code,
            child: ListTile(
              minTileHeight: 64,
              contentPadding: EdgeInsets.zero,
              shape: const Border(bottom: BorderSide(color: line)),
              title: Text(language.ownName, style: const TextStyle(fontSize: 18, color: ink)),
              subtitle: language.name == language.ownName ? null : Text(language.name, style: body),
              trailing: language.code == status.language.code ? const Icon(Icons.check, color: ink) : null,
              onTap: () => widget.model.setLanguage(language),
            ),
          ),
        if (found.isEmpty) const Text('No language with that name.', style: body),
      ],
    );
  }
}

class _Settings extends StatelessWidget {
  const _Settings({required this.model, required this.openLanguages});
  final KeyboardModel model;
  final VoidCallback openLanguages;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      _WaySwitch(
        label: 'Floating bubble',
        text: switch (model.status!) {
          KeyboardStatus(bubble: true, keyboard: true) => 'Hidden while the voice keyboard is on',
          KeyboardStatus(bubble: false, bubbleAllowed: true) =>
            'Off. It still has its Accessibility permission, which you can remove in Android settings.',
          _ => 'A small microphone beside your own keyboard',
        },
        on: model.status!.bubble,
        onChanged: (on) => on ? _turnOn(context, model, Way.bubble) : model.switchBubble(false),
      ),
      _WaySwitch(
        label: 'Voice keyboard',
        text: 'Replaces your keyboard. The bubble hides while it is on.',
        on: model.status!.keyboard,
        // Android decides which keyboard is used, so turning off means choosing another one.
        onChanged: (on) => on ? _turnOn(context, model, Way.keyboard) : model.chooseKeyboard(),
      ),
      InfoRow(
        label: 'Microphone',
        value: model.status!.microphone ? 'Allowed' : 'Off. Tap to allow.',
        onTap: model.status!.microphone ? null : model.allowMicrophone,
      ),
      InfoRow(label: 'Language', value: model.status!.language.ownName, onTap: openLanguages),
      InfoRow(label: 'Try it', onTap: () => _open(context, const TryScreen())),
      InfoRow(label: 'Privacy', onTap: () => _open(context, const PrivacyScreen())),
      InfoRow(
        label: 'Licenses',
        onTap: () => showLicensePage(context: context, applicationName: 'Floating Voice'),
      ),
      if (model.status!.keyboard) ...[
        const SizedBox(height: 20),
        const Text(
          'Go back to your old keyboard',
          style: TextStyle(fontFamily: 'serif', fontSize: 22, color: ink),
        ),
        const SizedBox(height: 8),
        const Text('Pick it from the list. Floating Voice stays here if you want it again.', style: body),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: model.chooseKeyboard, child: const Text('Choose keyboard')),
      ],
    ],
  );
}

class _WaySwitch extends StatelessWidget {
  const _WaySwitch({required this.label, required this.text, required this.on, required this.onChanged});
  final String label;
  final String text;
  final bool on;
  final ValueChanged<bool> onChanged;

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
      child: SwitchListTile(
        title: Text(label, style: const TextStyle(fontSize: 16, color: ink)),
        subtitle: Text(text, style: const TextStyle(fontSize: 15, color: muted)),
        value: on,
        onChanged: onChanged,
      ),
    ),
  );
}

class TryScreen extends StatelessWidget {
  const TryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Try it')),
    body: LayoutBuilder(
      builder: (context, box) {
        // Sideways, the keyboard leaves room for the field only.
        final short = box.maxHeight < 240;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: short ? 4 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!short) ...const [
                Text(
                  'Tap the microphone and speak. ✓ finishes, ✕ removes the words. Nothing here is saved.',
                  style: body,
                ),
                SizedBox(height: 16),
              ],
              Expanded(
                key: const ValueKey('field'),
                child: TextField(
                  autofocus: true,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(fontSize: 18, height: 1.5),
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    contentPadding: EdgeInsets.all(short ? 8 : 16),
                    hintText: 'Your words appear here',
                    hintStyle: body.copyWith(fontSize: 18),
                  ),
                ),
              ),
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
    ('It listens only when you tap', 'The microphone starts with your tap and stops at ✓, ✕ or after 60 seconds.'),
    ('Speech becomes text on this phone', 'The app has no internet access.'),
    ('Nothing is kept', 'No recordings, no text and no history.'),
    ('Password fields are off limits', 'Voice is turned off there.'),
    (
      'What the bubble can see',
      'Whether you are in a text field, what kind it is, the cursor, and the few characters next to it. '
          'Not the rest of your screen.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Privacy')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text('Your voice stays here', style: title),
        const SizedBox(height: 24),
        for (final (heading, text) in _points) ...[
          Text(
            heading,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: ink),
          ),
          const SizedBox(height: 4),
          Text(text, style: body),
          const SizedBox(height: 24),
        ],
      ],
    ),
  );
}
