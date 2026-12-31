# Android architecture
Minimum API 33, arm64. Kotlin keyboard service, independent of the Flutter app.

```
Flutter app (setup, settings) ── MethodChannel ── MainActivity
                                                     │ shared preferences
VoiceKeyboardService ── VoicePanel (views)           │
        │                                            │
        └── Dictation ── microphone thread → bounded queue → speech thread → JNI → TinyASR
```

## Bubble
```
BubbleService (AccessibilityService) ── BubbleWindow (accessibility overlay)
        └── the same Dictation as the keyboard
```
- Only `flagInputMethodEditor`: Android tells the service about the focused field, cursor and composing text. No window content, no events, no gestures, no key filtering.
- This connection has no composing text of its own, so live words are changed with the smallest delete and insert (`LiveEdit`).
- Before every change, the service checks that exactly the words it wrote are still in front of the cursor. If the user typed, moved or sent, it stops and leaves everything alone.
- The user's keyboard may be composing a word at the cursor, and Android replaces that word on insert. A half-typed word is taken over and written back. A word around the cursor is released first.
- Android can mute the microphone without an error. `Microphone` checks for that and reports it.

## Files
`bubble/` service, window, live edits. `ime/` service, panel, field rules. `speech/` model store, engine binding, transcript reducer, dictation. `cpp/` JNI. `lib/` Flutter screens.

## Field rules
Dictation runs only when the field is a text field, is not a password, and the phone is unlocked. The "no personalized learning" flag is allowed, because the keyboard never learns or stores anything. Private browsing and chat apps with an incognito keyboard setting depend on this.
The keyboard asks the field only for the character before the cursor (to decide on a space) and, on Delete, the last 64 characters. Both are used at once and dropped. Never on password fields.

## Insert
1. On tap, remember the cursor. A selection is refused.
2. While speaking, `setComposingText` replaces the words so far. `LiveText` separates our own cursor movements from the user's.
3. A new field, a moved cursor, a field cleared by Send, a hidden keyboard or a lock stops the recording. Words already shown stay.
4. ✓ finishes recognition and `commitText` replaces the live words once. ✕ replaces them with nothing. Never retry, press Enter or run the field's action.

## Microphone
Permission is requested in the app, from a visible screen. The keyboard may record while its window is visible. No foreground service and no start on boot. If another app holds the microphone, say so. `Microphone` refuses to start in a phone or internet call and lets go when one rings. `ScreenWatch` stops the recording when the screen goes off, because Android does not always close the text field then.

## Permissions
`RECORD_AUDIO` only. No `INTERNET` in release builds (Flutter adds it to debug builds for its tools). The bubble is an accessibility service, which the user switches on in Android settings. The keyboard works without it.

The application ID is still `com.example.keyboard`. Pick a real one before any store upload, since it cannot change afterwards.
