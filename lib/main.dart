import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'keyboard.dart';
import 'screens/home.dart';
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

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Floating Voice',
    debugShowCheckedModeBanner: false,
    theme: theme,
    home: ListenableBuilder(
      listenable: _model,
      builder: (context, _) => switch (_model.status) {
        null => const Scaffold(),
        KeyboardStatus(setUp: true) => HomeScreen(model: _model),
        _ => SetupScreen(model: _model),
      },
    ),
  );
}
