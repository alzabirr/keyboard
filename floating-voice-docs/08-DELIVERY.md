# Milestones
- **M0 Proof**: keyboard opens in another app, listens on tap, inserts Bengali and English offline, stops when the field changes.
- **M1 App**: setup, home, languages, settings, privacy.
- **M2 Real voices**: owner tests on a phone with real speech, accuracy, speed, memory.
- **M3 Hardening**: the full 07 matrix, accessibility, interruptions.
- **M4 Release**: application ID, signing, licences, policy, store forms.

## Open decision before "all 75 languages"
All 38 models are about 1.36 GB. Either ship them inside the app through Play's install-time packs, or add a download step, which needs internet permission and changes the privacy promise. Decide after M2.

## Checks
`flutter analyze`, `flutter test`, `cd android && ./gradlew :app:testDebugUnitTest`, `flutter build apk --debug`, and before release `flutter build appbundle --release`. Record real results. Do not push or publish without the owner's word.
