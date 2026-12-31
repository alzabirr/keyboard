# UI contract: J (Dots)
White, black and dotted circles. One idea everywhere: a ring of dots that fills as setup advances and moves with your voice.

## Tokens
Ink #111111. Paper #FFFFFF. Keyboard background #F4F4F4 with top line #D2D2D2. Cards #F7F7F7, border #E2E2E2, radius 10. Control border #8A8A8A. Secondary text #5F5F5F. Dots #7D7D7D.
Headings use the phone's serif font, everything else its sans. Bengali uses the phone's Bengali font. The drawings used Playfair Display and Inter. Swapping them in later needs only font files. Body 16sp. Touch targets at least 48dp.

## Dots
In a 260-unit square centred at 130: 36 dots per ring. Field rings from radius 16 to 124, step 12, dot 1.3 radius. Setup and home ring radius 88, dot 5. Listening dots start at radius 52, step 12, and the number per spoke follows the microphone level.

## Keyboard
320dp tall, 208dp in landscape. Padding 14 top, 16 sides.
- **Ready**: language pill left, "Other keyboard" right. Below: New line, dotted circle with a 96dp black microphone, Delete.
- **Listening**: "Listening in Bengali". ✕ left, moving dots, black ✓ right.
- **Finishing**: after ✓, "Finishing". ✕ still cancels.
- **Language**: "Speak in", ✕ to close, one pill per language, the chosen one black. A link opens the app's language screen.
- **Blocked**: a plain sentence saying why, plus Other keyboard.
- Messages: "I heard nothing. Try again." "Stopped listening. Your words so far were kept." "Time is up. Tap the microphone to go on." "Text is selected. Tap where you want to type."

Words appear in the text field itself, underlined until they are final. The keyboard does not repeat them.

## Bubble
- **Ready**: 56dp black circle with a white microphone and a thin light edge, resting 12dp from the side. Drag it anywhere, it settles at the nearer side and remembers its height. With the phone on its side it has its own height, so it does not cover the keys. A drag never starts recording.
- **Recording**: opens into a 216 × 56dp black capsule: ✕, moving dots, ✓.
- **Messages**: a short sentence in the same capsule for 2.5 seconds, such as "I heard nothing".
- The language is changed in the app.

## App
Welcome → How do you want to talk? → steps → Home, Languages, Settings, Privacy.
Keyboard steps: 1 turn on the keyboard, 2 make it your keyboard, 3 allow the microphone. Bubble steps: 1 allow the bubble, with the full explanation, 2 allow the microphone. The ring fills as steps are finished. The app checks the real state whenever it comes back into view.
Home: ready state, language, microphone, Try it. Setup is shown once, to new users only. After that, Home says when something is off and turns it on in place. The switches in Settings act at once when Android already allows it. Otherwise one page without step numbers explains what is missing and closes by itself.

## Check
TalkBack labels, 200% text, reduced motion, landscape, and three-button and gesture navigation.
