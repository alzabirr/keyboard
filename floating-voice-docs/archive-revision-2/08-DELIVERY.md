# Milestones
M0 — Risk proof first. Minimal native floating button, regular keyboard unchanged, consent gate, test safe dummy insertion, separately verify real microphone with the companion in background, then connect both bundled models through JNI. Demonstrate a fresh offline end-to-end draft and stale-target rejection. If platform or policy blocks core behavior, document the blocker and local pad separately. Never approve M0 on mocks alone.
M1 — Finish companion setup, practice, language choice, privacy, decline, disable and recovery.
M2 — Harden cache, native memory, worker lifecycle, audio interruption, cold start and accuracy.
M3 — Polish exact overlay states from the reference, drag, accessibility, editor validation and race tests.
M4 — Device matrix, policy review, signed build procedure, notices and internal testing. No automatic upload.

Run flutter doctor -v, flutter analyze, flutter test, Android unit tests, flutter build apk --debug and applicable release checks. Run flutter build appbundle --release and inspect final manifest, model files and ABI contents before distribution. Record commands and actual exit status. No secrets in source control.

Continuation prompt after explicit review:
“Read CLAUDE.md and floating-voice-docs/STATUS.md. I approve the completed milestone. Implement only the next milestone in 08-DELIVERY.md, preserve the regular keyboard, verify the applicable QA cases, update evidence and stop for review.”
