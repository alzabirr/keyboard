# Floating Voice Assistant • Android design and implementation kit
Revision 2 • 31 December 2026 • Working title only

This replaces the earlier keyboard plan. Keep your existing keyboard throughout. Do not enable a custom IME. This package is a specification with a visual reference and an estimator. It contains no app binary, TinyASR weights or verified device results.

1. Use an Android-enabled Flutter repository dedicated to dictation. If you already started the voice keyboard project, use that repository on a new branch. Keep the meeting recorder separate. If starting from scratch, run flutter create --platforms=android floating_voice in a new parent folder, then open floating_voice.
2. Extract and copy the entire floating-voice-docs folder next to pubspec.yaml. Keep this folder name. Archive old keyboard instructions outside the active documentation or clearly mark them superseded. Never replace source files by extracting this kit.
3. Open that project in Claude Code. Paste CLAUDE-START.txt once. It directs Claude to implement M0 only. The PNG shows the overlay in context. No part of the chat or keyboard belongs to this app.
4. Connect a test phone running Android 13 or newer. Use dummy messages. Manually grant permissions only after reviewing them. Check Gboard remains selected. Do not send test messages.
5. Review STATUS.md and the device evidence. Stop if microphone capture or insertion is unreliable. After approval, use the continuation prompt in 08-DELIVERY.md.

Read 01–09 in order. Primary test scenario: type into an unsent chat draft using the bubble. A visible, user-initiated in-app dictation pad is the fallback. The feasibility of system-wide behavior and store approval remains open.
