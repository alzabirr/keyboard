# Product requirements
## User story
While composing a reply, I want to tap a small floating microphone, speak, and confirm the words at the cursor without replacing my keyboard or sending the message. My audio stays on my phone.

## Scope and acceptance
|ID|Requirement|Proof|
|---|---|---|
|F1|Retain the current keyboard|Same default IME before, during and after setup. No IME switch or installation flow.|
|F2|Show a movable bubble only for eligible focused fields while enabled|Tap activates it, drag never starts recording. Hide on blur, scroll away from the editor where detectable, lock, sensitive input, service disconnect or disable.|
|F3|Offline from first launch|Both bundled languages work from a fresh offline install without cache or account.|
|F4|Tap to listen|Visible tap starts capture. Live waveform reflects measured audio. No hotword, boot capture or hidden listening.|
|F5|User controls insertion|X discards. Checkmark stops, finalizes and requests one insertion at the original cursor. No host writes before confirmation. Never send.|
|F6|Protect existing text|Cancel on editor, cursor, selection, composition or app change. No replacing entire fields. Preserve Unicode.|
|F7|Language selection|English UI. Bengali and English speech selectable in companion settings. One language per utterance.|
|F8|Recover and disable|In-app test pad works without accessibility. Permission denial has a clear exit. Master switch and system disable route always available.|
|F9|Privacy|No transcript or recording history, analytics, advertising or network inference. No clipboard use in floating mode.|

Default limit 60 seconds per utterance. Warn at 55 seconds. At timeout stop audio and show a pending confirmation, never auto-insert. A failed or stale write cannot trigger an automatic retry. Do not claim support for every app. Exclude full keyboard, generic automation, AI rewriting, translation, meeting library, iOS and mixed-language guarantees. Treat the app as a general productivity tool.
