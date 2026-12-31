# Floating Voice • talk instead of typing on Android
Revision 5 • 31 December 2026 • Working title only

Floating Voice offers two ways to talk, and the user picks one or both:
- **Floating bubble**: keep your own keyboard. A small microphone appears when you tap a text field.
- **Voice keyboard**: a keyboard with a microphone and no letter keys.

Both use the same speech engine, and in both the words appear in the field while you speak. The bubble hides while the voice keyboard is chosen.

`archive-revision-2` holds the first bubble plan. Its interaction (microphone, then ✕ waves ✓) is back, but in the J (Dots) style. Follow the files in this folder, not the archive.

## What changed since Revision 2
| Before (Revision 2) | Now | Reason |
|---|---|---|
| Bubble only | Bubble or our own keyboard | The owner wants users to choose |
| Text shown only after ✓ | Text appears while speaking | Owner decision after trying the app |
| Espresso and cream capsule | J (Dots): white, black, dotted circles | Final design choice |

## Read in order
01 requirements, 02 design, 03 Android, 04 speech, 05 estimates, 06 privacy, 07 tests, 08 milestones, 09 sources. `STATUS.md` holds the evidence. `FULL-DOCUMENT.md` is the whole story in Bengali for the owner. Keep it in step with these files.

## Build
1. `tools/fetch_engine.sh` downloads the pinned engine and models and builds the engine. Needs Rust with the `aarch64-linux-android` target and NDK 28.2.13676358. Run once.
2. `flutter build apk --debug --target-platform android-arm64`

Use dummy text for every test. Never send a test message.
