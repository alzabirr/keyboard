# Privacy and release checks
## What the user is told
"Your voice stays here." It listens only when you tap the microphone. Speech becomes text on this phone, without the internet. Nothing is kept. Password fields are off limits.

Android itself warns that a keyboard may collect everything you type. Setup says this before it appears, so it is not a surprise.

The bubble has its own explanation, shown before Android's Accessibility page opens. It says what the bubble can see, and nothing appears until the user agrees. Turning it off in the app hides it at once but keeps the Android permission, so it can be turned on again with one tap. Settings says so, and Android settings can remove the permission.

## Rules for the code
- Live words reach the app being typed in before ✓. That app can see the draft, and a chat app may show "typing". Say so in the privacy policy.
- Never log audio, recognised text, field contents or the names of other apps. This includes native code and crash messages.
- Keep audio and text in memory only, and drop them when a recording ends.
- No clipboard, history, analytics or network.

## Before release
- Confirm the release manifest asks for `RECORD_AUDIO` and nothing else sensitive.
- Google Play reviews every use of Accessibility. The app is declared as not an accessibility tool, so it needs a declaration, the in-app explanation and a video. Approval is not assured. If it is refused, ship the keyboard alone.
- Complete Google Play's Data safety form and publish a privacy policy with real contact details.
- Include the TinyASR (Apache 2.0) and Silero VAD (MIT) licences. TinyASR says its models were trained mainly on YODAS v3 (CC BY 3.0).
- Sign with a private release key. Builds are currently signed with debug keys.

This is a checklist, not a finished privacy policy.
