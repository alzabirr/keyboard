# Product requirements
## User story
Wherever I can type, I want to speak instead and watch the words appear at my cursor as I talk. My voice stays on my phone and nothing is sent for me.

## Scope and acceptance
|ID|Requirement|Proof|
|---|---|---|
|F0|Two ways, one or both|Setup asks which. Either can be added or turned off later. The bubble needs its explanation accepted first.|
|F1|Works as a keyboard in any app|Opens on a text field once chosen. "Other keyboard" returns to the previous one in one tap.|
|F1b|Bubble beside the user's own keyboard|Appears on text fields, hides elsewhere and in passwords. Can be dragged. The chosen keyboard never changes.|
|F2|Voice only keyboard|Microphone, New line, Delete, language and Other keyboard. No letter keys.|
|F3|Offline from first launch|Every listed language works from a fresh offline install.|
|F4|Tap to listen|Only a visible tap starts the microphone. The dots move with measured sound. No hotword and no hidden listening.|
|F5|User controls insertion|Words appear in the field while speaking (owner decision, 31 December 2026). ✓ stops and puts in the final sentence. ✕ removes the new words and leaves older text alone. Never sends.|
|F6|Protect existing text|Stop if the field, cursor or app changes, and keep the words already shown. Words must not return after the user presses Send. Never overwrite a selection. Preserve Unicode.|
|F7|Language|English interface. One spoken language at a time, changed from the keyboard or the app.|
|F8|Setup and recovery|Three clear steps: turn on, choose, allow microphone. Each refusal has a way forward. Settings explain how to go back to the old keyboard.|
|F9|Privacy|No history, recordings, analytics, ads, clipboard or network.|

## Rules
- 60 seconds per recording. Warn at 55. At 60 stop the microphone and keep the final sentence.
- Password fields: no dictation and no reading of the field. Offer the other keyboard.
- Number, phone and date fields: no dictation. Spoken words do not fit them.
- New line only where the field accepts several lines. It never presses Send, Search or Done.
- Delete removes the last word.

## Languages
First build: Bengali and English. The design has room for all 75 TinyASR languages, but the app lists only the ones it contains. The full set is about 1.36 GB, so how to deliver it is an open decision (see 08).

## Not included
Letter keys, Bengali typing layout, AI rewriting, translation, meeting recording, iOS, mixed-language accuracy promises.
