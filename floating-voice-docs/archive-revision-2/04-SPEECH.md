# On-device speech
## Language map
| Selection | Bundled file | Session code |
|---|---|---|
| Bengali | bn.tzf.gz | bn |
| English | en-ru-uk.tzf.gz | en |
| Shared speech detection | silero_vad.onnx.gz | no language |
| Japanese, optional future only | ja.tzf.gz | ja |

A pack can include several languages. One recognition session accepts exactly one supported language. English uses the shared English/Russian/Ukrainian pack with en selected. Show only supported product languages. Switching at idle ends the previous session, releases unused weights and prepares the next pack. Switching within a shared pack may reuse weights but needs a new session. Do not infer bilingual accuracy. Optional TinyLID can suggest a language, not supply missing weights.

## Build and cache
Pin a reviewed engine commit plus compatible pack revision. Record URL, exact bytes, SHA-256, license, API version, languages and unpacked limits per artifact in a build manifest. Verify in CI, reject missing hashes and Git LFS pointer files. Bundle compressed files once as Android assets, never duplicate as Flutter assets. Stream selected pack and shared VAD through gzip into a bounded temporary directory in noBackupFilesDir. Verify bytes, test load, then atomically promote by revision. Use a single lock across setup and IME. Recover interrupted extraction. Avoid deleting active paths. No network fallback. Cache both unpacked packs only if space permits. Bundled assets stay installed even when unloaded.

## Engine
Pin include/tinyasr.h and Cargo.lock. Verify host cargo build --release --features c-api then cross-compile aarch64-linux-android with a matching NDK linker. Link libtinyasr.a into a JNI shared object via CMake. Test release symbols, ABIs and native page-size compatibility. Verify tinyasr_version and check errors from tinyasr_load_file with raw TZF and ONNX paths. Inspect language list before session creation.

Use AudioRecord mono PCM16 and normalize to 16 kHz mono float in [-1,1]. Resample properly if needed. Feed sample counts, not bytes. Start with 40 ms frames (640 samples) and a 1-second bounded queue. On sustained overflow stop and explain the failure. Never silently drop speech. Serialize all session operations off the UI thread. Copy borrowed JSON before the next native call, handle errors and decode UTF-8 without corrupting Bengali. No native handles exposed to UI.

tinyasr_session_new → push frames via tinyasr_session_push → on Stop close capture, drain frames, call tinyasr_session_finish once and consume last events → tinyasr_session_free. Release model objects only after jobs end, following pinned header. Cancel discards all output. Handle process restarts from clean idle.

## Reducer test
partial replaces the provisional open/tail text. commit appends finalized words and retires previous provisional text. replace overwrites committed text if supplied. eou is a boundary signal, never an insert. Preserve word spacing per pinned examples. Test partial "meet", partial "meet at", commit "Meet at ten." then finish. The host stays empty until explicit confirmation and receives one sentence exactly once.
