# UI contract
See Overlay-Reference.png, left to right. Reproduce only the original small floating controls. The messaging app and keyboard are context. Do not draw an imitation keyboard, modify the host UI or depend on chat messages.

## Tokens
Espresso #382014, cream #FFF7EC, waveform #F7BE78, ink #2C1C14. System sans with Bengali fallback. 16sp body, 14sp actions. Minimum touch target 48dp. Round mic 52dp, 24dp cream icon. Active capsule approximately 216 × 56dp with 48dp Cancel and Insert targets. Size expands for accessibility. Small shadow for contrast. No full-width overlay or invisible touch layer.

## State transitions
- Off or blocked: no window. Ready: one mic near the right edge, initially 12dp inset and above the IME plus a tested composer clearance. Use available insets and safe bounds. If geometry is unreliable, let the user reposition or disable the feature. Never cover navigation or security prompts.
- Drag beyond platform slop moves the bubble. Clamp on rotation and keyboard resize. Save only normalized edge and height locally. A drag suppresses click.
- Tap: revalidate editor and permission. Show Preparing with cancel. Start only when capture succeeds. A short pulse indicates active audio. Listening shows X, waveform and check. Provide TalkBack descriptions “Cancel dictation” and “Stop and insert”. No live text exposed over another app.
- Check: lock repeated taps, stop capture immediately, show progress until final text. Allow cancellation before dispatch. Revalidate then insert once. Return to idle. The host Send button remains untouched.
- X, device lock or invalid editor: invalidate the operation, release audio and remove transient UI. Silence: “No speech detected.” Ambiguous write: “Check the text field before trying again.” Never display captured text in a toast.
- Test reduced motion, large fonts, dark hosts, left-handed arrangement and focus navigation. Do not announce individual waveform changes.

## Companion app
Setup → try locally → optional floating dictation disclosure → explicit acceptance → user opens accessibility settings → verify on return → test in a dummy field. Ask for mic access from a visible activity on first requested use. Settings: master enable, language, bubble position reset, test pad, privacy, service disable instructions and licenses. If access is declined, leave local mode available. No repeated prompts.
