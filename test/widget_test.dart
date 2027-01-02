import 'dart:ui' show PictureRecorder;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyboard/main.dart';
import 'package:keyboard/screens/home.dart';
import 'package:keyboard/screens/opening.dart';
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
      'version': '1.0.0',
      'enabled': false,
      'selected': false,
      'overlay': false,
      'bubble': false,
      'bubbleAllowed': false,
      'microphone': false,
      'language': 'bn',
      'dark': false,
      'languages': [
        {'code': 'bn', 'name': 'Bengali', 'ownName': 'বাংলা'},
        {'code': 'en', 'name': 'English', 'ownName': 'English'},
      ],
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'status') {
        return phone;
      }
      if (call.method == 'finishSetup') phone['setUp'] = true;
      if (call.method == 'switchBubble') phone['bubble'] = call.arguments as bool;
      if (call.method == 'takePage') return page;
      if (call.method == 'allowMicrophone') phone['microphone'] = true;
      if (call.method == 'setDark') phone['dark'] = call.arguments as bool;
      if (call.method == 'setLanguage') phone['language'] = call.arguments as String;
      return null;
    });
  });

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  // Loops stand still, so the screens settle. One test below runs with full motion.
  void lessMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// With full motion the logo comes first, and the page moves in after it.
  Future<void> afterOpening(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> start(WidgetTester tester) async {
    lessMotion(tester);
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Finder tabNamed(String name) => find.byWidgetPredicate((w) => w is Tooltip && w.message == name);

  /// The bar at the bottom shows icons, and a name only for the open page.
  Future<void> openTab(WidgetTester tester, String name) async {
    await tester.tap(tabNamed(name));
    await tester.pumpAndSettle();
  }

  /// From the welcome page to the first permission.
  Future<void> toPermissions(WidgetTester tester) async {
    await tap(tester, 'Get started');
    expect(find.text('Wave Text turns your voice into text in every app'), findsOneWidget);
    await tap(tester, 'Next');
    expect(find.textContaining('with the Bubble', findRichText: true), findsOneWidget);
    await tap(tester, 'Next');
    expect(find.text('How it works'), findsOneWidget);
    await tap(tester, 'Next');
    await tap(tester, 'Change language');
    await tap(tester, 'English');
    expect(phone['language'], 'en');
    await tap(tester, 'Done');
    expect(find.text('English'), findsOneWidget);
    await tap(tester, 'Next');
    expect(find.text('Let Wave Text appear over other apps'), findsOneWidget);
  }

  /// The permissions of the bubble have no way around them.
  Future<void> allowBubble(WidgetTester tester) async {
    expect(find.text('Not now'), findsNothing);
    phone['overlay'] = true;
    await resume(tester);
    expect(find.text('Turn on Wave Text'), findsOneWidget);
    await tap(tester, 'Open settings');
    await tap(tester, 'Agree');
    phone.addAll({'bubble': true, 'bubbleAllowed': true});
    await resume(tester);
    expect(find.text('Let it hear you'), findsOneWidget);
  }

  /// The choice comes after the permissions.
  Future<void> choose(WidgetTester tester, String way) async {
    expect(find.text('How do you want to talk?'), findsOneWidget);
    await tap(tester, way);
    await tap(tester, 'Next');
  }

  Future<void> finish(WidgetTester tester) async {
    expect(find.text('You’re all set'), findsOneWidget);
    expect(calls, isNot(contains('finishSetup')));
    await tap(tester, 'Finish');
    expect(find.text('Ready when you are'), findsOneWidget);
  }

  void ready() => phone.addAll({'enabled': true, 'selected': true, 'microphone': true});

  test('the opening draws nothing while the screen has no size yet', () {
    const painter = OpeningPainter(time: 0, page: Colors.white, ink: Colors.black);
    painter.paint(Canvas(PictureRecorder()), Size.zero);
  });

  testWidgets('setup follows the real state of the phone', (tester) async {
    await start(tester);
    await toPermissions(tester);
    await allowBubble(tester);
    await tap(tester, 'Allow microphone');
    await choose(tester, 'Voice keyboard');
    await tap(tester, 'Open settings');
    expect(calls, contains('openKeyboardSettings'));

    // Coming back without turning it on stays there.
    await resume(tester);
    expect(find.text('Turn on the keyboard'), findsOneWidget);

    phone['enabled'] = true;
    await resume(tester);
    expect(find.text('Make it your keyboard'), findsOneWidget);

    phone['selected'] = true;
    await resume(tester);
    await finish(tester);
  });

  testWidgets('the bubble explains itself before Android settings open', (tester) async {
    await start(tester);
    await toPermissions(tester);
    await tap(tester, 'Open settings');
    expect(calls, contains('openOverlaySettings'));
    // Coming back without allowing it stays there.
    await resume(tester);
    expect(find.text('Let Wave Text appear over other apps'), findsOneWidget);

    phone['overlay'] = true;
    await resume(tester);
    expect(find.text('Turn on Wave Text'), findsOneWidget);
    await tap(tester, 'Open settings');
    expect(find.text('What Wave Text accesses'), findsOneWidget);
    // A no leads back to the page before.
    await tap(tester, 'Not now');
    expect(find.text('Turn on Wave Text'), findsOneWidget);
    await tap(tester, 'Open settings');
    expect(calls, isNot(contains('openBubbleSettings')));

    await tap(tester, 'Agree');
    expect(calls, contains('openBubbleSettings'));
    await resume(tester);
    expect(find.text('What Wave Text accesses'), findsOneWidget);

    phone.addAll({'overlay': true, 'bubble': true, 'bubbleAllowed': true});
    await resume(tester);
    await tap(tester, 'Allow microphone');
    await choose(tester, 'Floating bubble');
    await finish(tester);
  });

  testWidgets('the bubble asks for the microphone again once it is chosen', (tester) async {
    await start(tester);
    await toPermissions(tester);
    await allowBubble(tester);
    await tap(tester, 'Not now');
    await choose(tester, 'Floating bubble');
    await tap(tester, 'Allow microphone');
    await finish(tester);
  });

  testWidgets('the keyboard asks for the microphone again once it is chosen', (tester) async {
    await start(tester);
    await toPermissions(tester);
    await allowBubble(tester);
    await tap(tester, 'Not now');
    await choose(tester, 'Voice keyboard');
    await tap(tester, 'Allow microphone');
    expect(find.text('Turn on the keyboard'), findsOneWidget);
    phone.addAll({'enabled': true, 'selected': true});
    await resume(tester);
    await finish(tester);
  });

  testWidgets('nobody goes back to a page of setup that is done', (tester) async {
    await start(tester);
    Future<void> noWayBack(String title) async {
      expect(find.byTooltip('Back'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.fling(find.byType(Scaffold).last, const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }

    await tap(tester, 'Get started');
    await noWayBack('Wave Text turns your voice into text in every app');
    for (var i = 0; i < 3; i++) {
      await tap(tester, 'Next');
    }
    await noWayBack('Select your language');
    await tap(tester, 'Next');
    await noWayBack('Let Wave Text appear over other apps');
    phone.addAll({'overlay': true, 'bubble': true, 'bubbleAllowed': true});
    await resume(tester);
    await noWayBack('Let it hear you');
    await tap(tester, 'Not now');
    await noWayBack('How do you want to talk?');
    await choose(tester, 'Voice keyboard');
    await noWayBack('Let it hear you');
    await tap(tester, 'Not now');
    await noWayBack('Turn on the keyboard');
    await tap(tester, 'Not now');
    await noWayBack('Almost there');
  });

  testWidgets('the microphone can wait, and setup does not claim to be finished', (tester) async {
    await start(tester);
    await toPermissions(tester);
    await allowBubble(tester);
    await tap(tester, 'Not now');
    await choose(tester, 'Voice keyboard');
    await tap(tester, 'Not now');
    await tap(tester, 'Not now');
    expect(find.text('You’re all set'), findsNothing);
    expect(find.text('Almost there'), findsOneWidget);
    expect(calls, isNot(contains('allowMicrophone')));
    await tap(tester, 'Finish');
    expect(find.text('I can’t hear you'), findsOneWidget);
  });

  testWidgets('a quick second tap does not skip a page', (tester) async {
    await tester.pumpWidget(const VoiceKeyboardApp());
    await afterOpening(tester);
    final at = tester.getCenter(find.text('Get started'));
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(tester.getCenter(find.text('Get started')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Wave Text turns your voice into text in every app'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('setup goes on where it was when Android closed the app', (tester) async {
    phone.addAll({'enabled': true, 'microphone': true});
    await start(tester);
    expect(find.text('Make it your keyboard'), findsOneWidget);
  });

  testWidgets('the introduction can be seen again and closed', (tester) async {
    ready();
    await start(tester);
    expect(calls, contains('finishSetup')); // Someone from an older version is not new.
    await openTab(tester, 'Settings');
    await tester.scrollUntilVisible(find.text('See the introduction again'), 200);
    await tap(tester, 'See the introduction again');
    await tap(tester, 'Get started');
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    await tap(tester, 'Close');
    expect(find.text('See the introduction again'), findsOneWidget);
  });

  testWidgets('with full motion every setup page runs and stops cleanly', (tester) async {
    await tester.pumpWidget(const VoiceKeyboardApp());
    await afterOpening(tester);
    expect(find.text('3x faster than typing'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    for (final heading in [
      'Wave Text turns your voice into text in every app',
      'How it works',
      'How it works',
      'Select your language',
    ]) {
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.text(heading), findsOneWidget);
      await tester.ensureVisible(find.text('Next'));
      await tester.pump();
      await tester.tap(find.text('Next'));
    }
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Let Wave Text appear over other apps'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the other way can be added from home', (tester) async {
    ready();
    await start(tester);
    await tester.scrollUntilVisible(find.text('Floating bubble'), 200);
    await tester.tap(find.text('Floating bubble'));
    await tester.pumpAndSettle();
    phone['bubble'] = true;
    await resume(tester);
    // Closes by itself.
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('Ready when you are'), findsOneWidget);
  });

  testWidgets('without the microphone Home asks for it', (tester) async {
    ready();
    await start(tester);
    phone['microphone'] = false;
    await resume(tester);
    expect(find.text('I can’t hear you'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Allow microphone'), 200);
    await tester.tap(find.text('Allow microphone'));
    await tester.pumpAndSettle();
    expect(phone['microphone'], true);
    expect(find.text('I can’t hear you'), findsNothing);
  });

  testWidgets('switches on Home never lead back to setup', (tester) async {
    phone.addAll({'overlay': true, 'bubble': true, 'bubbleAllowed': true, 'microphone': true, 'enabled': true});
    await start(tester);
    final bubble = find.widgetWithText(SwitchListTile, 'Floating bubble');
    final keyboard = find.widgetWithText(SwitchListTile, 'Voice keyboard');
    bool on(Finder tile) => tester.widget<SwitchListTile>(tile).value;

    // Off, which leaves nothing on at all, and on again. Twice.
    for (final expected in [false, true, false, true]) {
      await tester.ensureVisible(bubble);
      await tester.pumpAndSettle();
      await tester.tap(bubble);
      await tester.pumpAndSettle();
      expect(on(bubble), expected);
      expect(find.textContaining('Step'), findsNothing);
    }
    expect(calls, isNot(contains('openBubbleSettings')));

    // The keyboard goes straight to Android's list, both ways.
    await tester.ensureVisible(keyboard);
    await tester.pumpAndSettle();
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
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('Turned off'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const VoiceKeyboardApp());
    await tester.pumpAndSettle();
    expect(find.text('Turned off'), findsOneWidget);
  });

  testWidgets('a missing permission is explained without step numbers', (tester) async {
    ready();
    await start(tester);
    await tap(tester, 'Floating bubble');
    expect(find.text('Let Wave Text appear over other apps'), findsOneWidget);
    phone['overlay'] = true;
    await resume(tester);
    expect(find.text('Turn on Wave Text'), findsOneWidget);
    await tap(tester, 'Open settings');
    expect(find.text('What Wave Text accesses'), findsOneWidget);
    expect(find.textContaining('Step'), findsNothing);
    await tap(tester, 'Agree');
    expect(calls, contains('openBubbleSettings'));
    phone.addAll({'overlay': true, 'bubble': true, 'bubbleAllowed': true});
    await resume(tester);
    expect(find.text('Hidden while the voice keyboard is on'), findsOneWidget);
  });

  testWidgets('the keyboard can open the language screen', (tester) async {
    ready();
    page = 'languages';
    await start(tester);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(phone['language'], 'en');
  });

  testWidgets('dark mode is switched in settings and makes every page black', (tester) async {
    ready();
    await start(tester);
    Color page() => tester
        .widget<Material>(find.descendant(of: find.byType(Scaffold).last, matching: find.byType(Material)).first)
        .color!;
    await openTab(tester, 'Settings');
    expect(page(), Colors.white);
    expect(find.textContaining('keyboard is on'), findsNothing);
    await tap(tester, 'Dark mode');
    expect(phone['dark'], true);
    for (final name in ['Home', 'Language', 'Settings']) {
      await openTab(tester, name);
      expect(page(), Colors.black);
    }
    for (final name in ['Try it', 'How it works', 'Privacy']) {
      await tap(tester, name);
      expect(page(), Colors.black);
      // No black words on black.
      for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
        final color = text.text.style?.color;
        if (color != null) expect(color, isNot(const Color(0xFF111111)), reason: text.text.toPlainText());
      }
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }
    // The switch is at the top of the list, which was scrolled down.
    await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tap(tester, 'Dark mode');
    expect(page(), Colors.white);
  });

  testWidgets('the bar takes quick taps while its pill is still moving', (tester) async {
    ready();
    await tester.pumpWidget(const VoiceKeyboardApp());
    await afterOpening(tester);
    for (final name in ['Settings', 'Language', 'Home', 'Settings']) {
      await tester.tap(tabNamed(name));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Dark mode'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no page of the app shows Bengali letters', (tester) async {
    ready();
    await start(tester);
    final bengali = find.textContaining(RegExp('[\u0980-\u09FF]'), findRichText: true);
    for (final name in ['Home', 'Language', 'Settings']) {
      await openTab(tester, name);
      expect(bengali, findsNothing);
    }
    await tap(tester, 'How it works');
    expect(bengali, findsNothing);
    await tap(tester, 'Keyboard');
    expect(bengali, findsNothing);
  });

  testWidgets('the bar tells a screen reader every page and which one is open', (tester) async {
    final handle = tester.ensureSemantics();
    ready();
    await start(tester);
    for (final open in ['Language', 'Settings', 'Home']) {
      await openTab(tester, open);
      for (final name in ['Home', 'Language', 'Settings']) {
        final tab = find.descendant(of: find.byType(SafeArea).last, matching: find.bySemanticsLabel(name));
        expect(tab, findsOneWidget);
        expect(tester.getSemantics(tab), isSemantics(isButton: true, isSelected: name == open, hasTapAction: true));
        expect(tester.getSize(tabNamed(name)).width, greaterThanOrEqualTo(48));
      }
    }
    handle.dispose();
  });

  testWidgets('with full motion every page of the app runs and stops cleanly', (tester) async {
    ready();
    await tester.pumpWidget(const VoiceKeyboardApp());
    Future<void> watch() async {
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    await watch();
    for (final name in ['Language', 'Settings']) {
      await tester.tap(tabNamed(name));
      await watch();
    }
    for (final page in ['How it works', 'Privacy']) {
      await tester.ensureVisible(find.text(page));
      await tester.pump();
      await tester.tap(find.text(page));
      await watch();
      await tester.tap(find.byTooltip('Back'));
      await tester.pump(); // starts the way back
      await tester.pump(const Duration(seconds: 1));
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('screens fit a small phone with 200% text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester);
    await toPermissions(tester);
    await allowBubble(tester);
    await tap(tester, 'Allow microphone');
    await choose(tester, 'Voice keyboard');
    for (final given in ['enabled', 'selected']) {
      phone[given] = true;
      await resume(tester);
    }
    await finish(tester);
    for (final tab in ['Home', 'Language', 'Settings']) {
      await openTab(tester, tab);
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
    }
    for (final page in ['Try it', 'How it works', 'Privacy']) {
      await tester.drag(find.byType(ListView), const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(page), 100, scrollable: find.byType(Scrollable).first);
      await tap(tester, page);
      if (page != 'Try it') await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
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
