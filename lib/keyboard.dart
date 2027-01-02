import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The two ways to talk. The user can have either or both.
enum Way { keyboard, bubble }

class Language {
  const Language(this.code, this.name, this.ownName);
  final String code;
  final String name;
  final String ownName;
}

class KeyboardStatus {
  const KeyboardStatus({
    required this.setUp,
    required this.version,
    required this.enabled,
    required this.selected,
    required this.overlay,
    required this.bubble,
    required this.bubbleAllowed,
    required this.microphone,
    required this.language,
    required this.languages,
    required this.dark,
  });

  /// Setup was finished once. It never comes back, even when everything is turned off.
  final bool setUp;
  final String version;
  final bool enabled;
  final bool selected;

  /// Android lets the app show something over other apps.
  final bool overlay;

  /// Wanted, with everything that Android has to allow for it.
  final bool bubble;

  /// The user agreed to Accessibility and Android allows it.
  final bool bubbleAllowed;
  final bool microphone;
  final Language language;
  final List<Language> languages;

  /// Black pages and a black keyboard.
  final bool dark;

  bool get keyboard => enabled && selected;

  /// Either way of talking is enough.
  bool get ready => (keyboard || bubble) && microphone;
}

/// The phone's real keyboard state. Nothing here is assumed or remembered.
class KeyboardModel extends ChangeNotifier with WidgetsBindingObserver {
  KeyboardModel() {
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'pageWaiting') await takePage();
    });
    refresh();
    takePage();
  }

  static const _channel = MethodChannel('voice_keyboard');

  KeyboardStatus? status;

  /// Page the keyboard asked for: "languages" or "microphone".
  final page = ValueNotifier<String?>(null);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> takePage() async => page.value = await _channel.invokeMethod<String>('takePage');

  Future<void> refresh() async {
    final data = await _channel.invokeMapMethod<String, Object?>('status');
    if (data == null) return;
    final languages = [
      for (final item in data['languages']! as List)
        Language(item['code'] as String, item['name'] as String, item['ownName'] as String),
    ];
    // Everything already works when the app opens: this person is not new, setup just was not recorded.
    final on = data['enabled']! as bool && data['selected']! as bool || data['bubble']! as bool;
    final known = status == null && on && data['microphone']! as bool;
    if (known) await _channel.invokeMethod('finishSetup');
    status = KeyboardStatus(
      setUp: data['setUp']! as bool || known,
      version: data['version']! as String,
      enabled: data['enabled']! as bool,
      selected: data['selected']! as bool,
      overlay: data['overlay']! as bool,
      bubble: data['bubble']! as bool,
      bubbleAllowed: data['bubbleAllowed']! as bool,
      microphone: data['microphone']! as bool,
      language: languages.firstWhere((l) => l.code == data['language']),
      languages: languages,
      dark: data['dark']! as bool,
    );
    notifyListeners();
  }

  Future<void> openKeyboardSettings() => _channel.invokeMethod('openKeyboardSettings');
  Future<void> openOverlaySettings() => _channel.invokeMethod('openOverlaySettings');
  Future<void> openBubbleSettings() => _channel.invokeMethod('openBubbleSettings');

  Future<void> finishSetup() async {
    page.value = null;
    await _channel.invokeMethod('finishSetup');
    await refresh();
  }

  Future<void> switchBubble(bool on) async {
    await _channel.invokeMethod('switchBubble', on);
    await refresh();
  }

  Future<void> chooseKeyboard() => _channel.invokeMethod('chooseKeyboard');

  Future<void> allowMicrophone() async {
    await _channel.invokeMethod('allowMicrophone');
    await refresh();
  }

  Future<void> setLanguage(Language language) async {
    await _channel.invokeMethod('setLanguage', language.code);
    await refresh();
  }

  Future<void> setDark(bool on) async {
    await _channel.invokeMethod('setDark', on);
    await refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    page.dispose();
    super.dispose();
  }
}
