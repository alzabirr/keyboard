# Project status
31 December 2026. The project is not in Git, so there is no commit to cite.

**M0 Proof: PASS on the emulator, and with played speech on the A142.** **M1 App: voice keyboard and floating bubble built, checked on the emulator.** M2 to M4 not started.

|Item|Value|
|---|---|
|Device|Emulator, Medium Phone, Android API 37, arm64, sound off|
|Tools|Flutter 3.50.4, NDK 28.2.13676358, Rust stable|
|Engine|TinyASR c2e03f26442ab2e4b9e14c3919a85eede2f86d84, API 10|
|Models|Revision 0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239, checksums in `tools/models.txt`|
|Release APK, arm64|89.2 MB, debug-signed, never run on a device|
|Unpacked models, both languages|77 MB on the phone|

## Results
|Check|Result|
|---|---|
|`flutter analyze`|PASS, no issues|
|`flutter test`|PASS, 13 tests|
|Android unit tests|PASS, 20 tests|
|End-to-end tests in a separate app (`src/androidTest`)|PASS, 38 tests: 20 for the bubble, 16 for the keyboard, 2 in Contacts and Settings search in airplane mode. The full run was one small change earlier (doubled Bengali full stop); 3 of them were repeated on the final build|
|F1b bubble beside Gboard|PASS in the test app: live words in English and Bengali, ✕, half-typed word kept, cursor inside a word, send while speaking, changed field, hidden in passwords and on the home screen, drag, keyboard unchanged|
|F1b real microphone from the bubble while another app is open|PASS as a permission check. Android did not mute it, but the emulator's microphone is silent|
|F0 choice, explanation and Android's Accessibility page|PASS, the new setup was walked through on the emulator for both ways, with motion on and off|
|Bubble after lock and with the screen turned|PASS|
|Bubble with other keyboards than Gboard|NOT TESTED|
|F1 opens in other apps, returns to the previous keyboard|PASS in the test app, our Flutter field and Settings search|
|F4 real microphone opens and closes from the keyboard|PASS as a permission check. The emulator's microphone is silent|
|F5 English and Bengali appear while speaking, ✓ finishes, ✕ removes only the new words|PASS with computer speech, also in a web page text box|
|Send while speaking|PASS, the words do not come back|
|F6 changed field inserts nothing|PASS, words already shown are kept. Moved cursor, selected text, lock: PASS|
|F6b password, phone, one-line fields|PASS|
|F7 language change|PASS once. Damaged file: PASS, repaired by itself|
|F8 setup steps|PASS. Turning the keyboard on was done by command, not through the Settings screen. Refusals NOT TESTED|
|F9 release permissions|PASS, `RECORD_AUDIO` only, no internet|
|F9 log and stored files after dictating|PASS, no spoken words in the log, only models and the language choice stored|
|60 second limit|PASS|
|Phone call while listening|PASS by hand on the emulator: microphone released, works again after the call|
|Microphone busy in another app|NOT TESTED|
|A142, Android 17, build of 20:25|Screens fine. English and Bengali sentences played from a speaker were typed live in Try it. ✓ and ✕ PASS. "tintay" became "tinta aj". The build with the fixes below was installed afterwards|
|Large text, landscape|Looked at, fits. TalkBack NOT TESTED|
|Airplane mode|PASS on the emulator. The release build cannot use the network|
|Speed, memory while listening, accuracy with real people|NOT TESTED|

## Known
- New setup, Home and Settings: checked on the emulator, not yet on the phone. After this change the 21 main bubble and keyboard tests were repeated, not the other 17.
- Fixed: a faint square behind the round bubble, from the button's own shadow.
- Fixed after the owner reported it: turning a switch off in Settings sent the user back to setup. Checked on the emulator, not yet on the phone.
- Fixed in this round: the bubble kept listening during a phone call, the keyboard could keep listening after the screen went off, a damaged model was never repaired, the bubble covered keys in landscape, Bengali sentences could end in two full stops.
- Fixed: the app could crash a minute after switching to another keyboard. A test now covers it.
- Live words can change as the engine hears more. WhatsApp, Gmail and Chrome are NOT TESTED.
- Computer speech came back slightly wrong: "tintay" became "tinta". Real accuracy is unknown.
- Android shows a strong "full control" warning when the bubble is switched on. The app cannot change that text.
- Google Play may refuse the bubble's use of Accessibility, see 06.
- Only Bengali and English are included.
- The application ID is still `com.example.keyboard`.

## Next
M2: install the build with the new setup on the A142 with the owner's approval, then try real speech in both languages.

## Repeat the end-to-end tests
Use an emulator, since they change its keyboard. `BubbleTest` and `VoiceKeyboardTest` can run at the same time on two emulators (`-e class`). Build both packages, install them, then:
`adb -s <emulator> shell am instrument -w com.example.keyboard.test/androidx.test.runner.AndroidJUnitRunner`
