# On-device speech
TinyASR, API version 10, Apache 2.0. Source and model revisions are pinned in `tools/fetch_engine.sh`. File sizes and SHA-256 values are in `tools/models.txt`, which is also packed into the app and checked on the phone.

|Speech|File|Code|
|---|---|---|
|Bengali|bn.tzf.gz|bn|
|English|en-ru-uk.tzf.gz|en|
|Speech detection|silero_vad.onnx.gz|none|

A file can hold several languages, and a recording uses exactly one. Offer only the languages in the app's catalog.

## Storage
Android's build tools unpack assets ending in `.gz`, so the files are packed as `.gzip`. On first use the chosen model is unpacked to a temporary file in `noBackupFilesDir`, its checksum is verified, then it is renamed into place. An interrupted unpack is started again. Files from older revisions are removed. If the engine cannot open an unpacked file, both are unpacked again once. One model is loaded at a time and is released a minute after the keyboard closes.

## Audio
16 kHz mono PCM16, converted to float. 40 ms frames (640 samples) go through a 1 second queue, with a 2 second microphone buffer behind it. If both fill, stop and say so. Never drop speech silently. All engine calls run on one thread.

## Transcript
`partial` replaces provisional words. `commit` adds final words. `replace` overwrites them. `eou` is ignored. The engine ends an unfinished sentence with "...", which is removed because the speaker did not say it.

Text crosses JNI as UTF-8 bytes, because JNI's own string format damages some characters.
