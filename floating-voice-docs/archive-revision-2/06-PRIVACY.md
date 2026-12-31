# Disclosure and distribution gate
Treat this as a general dictation assistant. Do not set isAccessibilityTool=true for a general productivity app. Before using the accessibility API, assess narrower alternatives and document why they cannot meet the user-requested cross-app flow. Stop distribution of that feature if the actual use is not permitted. Approval is not assured.

## Draft standalone disclosure before opening system settings
“Floating dictation uses Android Accessibility to detect the active text field and cursor, show a microphone button and insert the words you confirm. Android may provide information about the app and field you are using. We process this information on your device for dictation. We do not save your speech or share it with our servers. The app you type into receives the text when you confirm. You can turn off floating dictation at any time in Settings.”
Buttons: “Not now” and “Agree and continue”. No preselected consent. Provide the full disclosure before system activation. Record only a local consent version. Verify this text against the actual build and explicitly disclose any further data access or sharing. The service must remain disabled in-app if enabled externally without consent.

Separate microphone explanation: “Tap the microphone to start. Tap the checkmark to stop and insert, or X to discard.” Request permission from a visible activity. Never record while hidden. Warn before optional manual Copy that clipboard contents may be available outside the app.

## Before release
- Review current Play AccessibilityService and User Data rules. Complete applicable permission declarations, store listing disclosure, Data safety and privacy policy with actual publisher/contact details and data practices. Supply a clear review video showing access, disclosure, accept, decline, disable, trigger and user-confirmed insertion. Reassess changes before publishing.
- Audit merged release permissions and third-party SDKs. No INTERNET in production. No background startup tricks, autonomous app actions, telemetry, transcript files, clipboard in overlay, screen scraping or interaction with security dialogs.
- Purge session buffers promptly. Never put host text, app identifiers, recordings or raw input events into logs or crash reports. Audit native logs too.
- Verify TinyASR, model, VAD and dependency license texts, attribution and modification notices. This is a checklist, not a reviewed public privacy policy.
