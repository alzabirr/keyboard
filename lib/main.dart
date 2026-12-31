import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'keyboard.dart';
import 'screens/home.dart';
import 'screens/opening.dart';
import 'screens/setup.dart';
import 'style.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [('TinyASR', 'tinyasr'), ('Silero VAD', 'silero_vad')]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/licenses/$file.txt'));
    }
  });
  runApp(const VoiceKeyboardApp());
}

class VoiceKeyboardApp extends StatefulWidget {
  const VoiceKeyboardApp({super.key});

  @override
  State<VoiceKeyboardApp> createState() => _VoiceKeyboardAppState();
}

class _VoiceKeyboardAppState extends State<VoiceKeyboardApp> {
  late final KeyboardModel _model = KeyboardModel();
  bool _waiting = true;

  @override
  void initState() {
    super.initState();
    // Nothing is drawn before it is known whether to draw it light or dark.
    WidgetsBinding.instance.deferFirstFrame();
    _model.addListener(_showFirstFrame);
  }

  void _showFirstFrame() {
    if (_waiting) WidgetsBinding.instance.allowFirstFrame();
    _waiting = false;
  }

  @override
  void dispose() {
    _showFirstFrame();
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => MaterialApp(
      title: 'Wave Text',
      debugShowCheckedModeBanner: false,
      theme: _model.status?.dark ?? false ? darkTheme : lightTheme,
      builder: (context, child) => Opening(
        ready: _model.status != null,
        page: _model.page,
        // Setup is always light.
        shade: _model.status?.setUp ?? false ? context.shade : Shade.light,
        child: child!,
      ),
      home: switch (_model.status) {
        null => const Scaffold(),
        KeyboardStatus(setUp: true) => HomeScreen(model: _model),
        _ => Theme(
          data: lightTheme,
          child: SetupScreen(model: _model),
        ),
      },
    ),
  );
}
