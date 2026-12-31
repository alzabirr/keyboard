import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyboard/main.dart';
import 'package:keyboard/screens/home.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const channel = MethodChannel('voice_keyboard');
  late Map<String, Object> phone;
  late List<String> calls;
  String? page;

  setUp(() {
    calls = [];
    page = null;
    phone = {
      'setUp': false,
      'enabled': false,
      'selected': false,
      'bubble': false,
      'bubbleAllowed': false,
      'microphone': false,
      'language': 'bn',
      'languages': [
        {'code': 'bn', 'name': 'Bengali', 'ownName': 'বাংলা'},
        {'code': 'en', 'name': 'English', 'ownName': 'English'},
      ],
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'status') {
        // As MainActivity does: finishing setup once is remembered.
        final on = phone['selected'] == true || phone['bubble'] == true;
        if (on && phone['microphone'] == true) phone['setUp'] = true;
        return phone;
      }
      if (call.method == 'switchBubble') phone['bubble'] = call.arguments as bool;
      if (call.method == 'takePage') return page;
      if (call.method == 'allowMicrophone') phone['microphone'] = true;
      if (call.method == 'setLanguage') phone['language'] = call.arguments as String;
      return null;
    });
  });

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  void ready() => phone.addAll({'enabled': true, 'selected': true, 'microphone': true});

  testWidgets('setup follows the real state of the phone', (tester) async {
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    expect(find.text('Talk instead of typing'), findsOneWidget);

    await tester.tap(find.text('Set up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voice keyboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Android settings'));
    expect(calls, contains('openKeyboardSettings'));

    // Coming back without turning it on stays on step 1.
    await resume(tester);
    expect(find.text('Step 1 of 3'), findsOneWidget);

    phone['enabled'] = true;
    await resume(tester);
    expect(find.text('Step 2 of 3'), findsOneWidget);

    phone['selected'] = true;
    await resume(tester);
    await tester.tap(find.text('Allow microphone'));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('the bubble explains itself before Android settings open', (tester) async {
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Floating bubble'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Accessibility permission'), findsOneWidget);

    await tester.ensureVisible(find.text('Not now'));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(calls, isNot(contains('openBubbleSettings')));

    await tester.tap(find.text('Floating bubble'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Agree and open settings'));
    await tester.tap(find.text('Agree and open settings'));
    expect(calls, contains('openBubbleSettings'));

    phone['bubble'] = true;
    await resume(tester);
    expect(find.text('Step 2 of 2'), findsOneWidget);
    await tester.tap(find.text('Allow microphone'));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('the other way can be added from home', (tester) async {
    ready();
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Floating bubble'), 200);
    await tester.tap(find.text('Floating bubble'));
    await tester.pumpAndSettle();
    phone['bubble'] = true;
    await resume(tester);
    // Closes by itself.
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('without the microphone Home asks for it', (tester) async {
    ready();
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    phone['microphone'] = false;
    await resume(tester);
    expect(find.text('Microphone is off'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Allow microphone'), 200);
    await tester.tap(find.text('Allow microphone'));
    await tester.pumpAndSettle();
    expect(phone['microphone'], true);
    expect(find.text('Microphone is off'), findsNothing);
  });

  testWidgets('switches in settings never lead back to setup', (tester) async {
    phone.addAll({'bubble': true, 'bubbleAllowed': true, 'microphone': true, 'enabled': true});
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final bubble = find.widgetWithText(SwitchListTile, 'Floating bubble');
    final keyboard = find.widgetWithText(SwitchListTile, 'Voice keyboard');
    bool on(Finder tile) => tester.widget<SwitchListTile>(tile).value;

    // Off, which leaves nothing on at all, and on again. Twice.
    for (final expected in [false, true, false, true]) {
      await tester.tap(bubble);
      await tester.pumpAndSettle();
      expect(on(bubble), expected);
      expect(find.textContaining('Step'), findsNothing);
    }
    expect(calls, isNot(contains('openBubbleSettings')));

    // The keyboard goes straight to Android's list, both ways.
    await tester.tap(keyboard);
    expect(calls.where((c) => c == 'chooseKeyboard'), hasLength(1));
    phone['selected'] = true;
    await resume(tester);
    expect(on(keyboard), true);
    await tester.tap(keyboard);
    expect(calls.where((c) => c == 'chooseKeyboard'), hasLength(2));
    phone['selected'] = false;
    phone['bubble'] = false;
    await resume(tester);
    expect(on(keyboard), false);

    // Even after a restart with everything off.
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Turned off'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    expect(find.text('Turned off'), findsOneWidget);
  });

  testWidgets('a missing permission is explained without step numbers', (tester) async {
    ready();
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SwitchListTile, 'Floating bubble'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Accessibility permission'), findsOneWidget);
    expect(find.textContaining('Step'), findsNothing);
    phone.addAll({'bubble': true, 'bubbleAllowed': true});
    await resume(tester);
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Hidden while the voice keyboard is on'), findsOneWidget);
  });

  testWidgets('the keyboard can open the language screen', (tester) async {
    ready();
    page = 'languages';
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(phone['language'], 'en');
  });

  testWidgets('screens fit a small phone with 200% text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    ready();
    await resume(tester);
    for (final tab in [Icons.language, Icons.tune]) {
      await tester.tap(find.byIcon(tab));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the test page fits sideways and keeps its text when turned', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 700);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TryScreen()));
    await tester.enterText(find.byType(TextField), 'dummy');
    tester.view.physicalSize = const Size(900, 153);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('dummy'), findsOneWidget);
  });
}
