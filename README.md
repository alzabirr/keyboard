<p align="center">
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="96" alt="Wave Text">
</p>

# Wave Text

Talk instead of typing on Android. Bengali and English, without the internet.

## What it does

- **Floating bubble:** keep your own keyboard. Tap a text field and a small bubble with the app’s logo appears beside it.
- **Voice keyboard:** a keyboard without letter keys, made only for talking.
- **Live text:** words appear while you speak. ✓ keeps them, ✕ removes only the new words.
- **Two languages:** Bengali and English.
- **Offline:** the speech models are inside the app.
- **Private:** speech becomes text on the phone. Nothing is stored or sent, and the release app has no internet permission.
- **Careful:** it does not work in password fields and never sends a message by itself.

## Links

| What | Link |
|---|---|
| TinyASR models (Telegram, Hugging Face) | https://huggingface.co/TelegramMessenger/TinyASR |
| TinyASR engine (source code) | https://github.com/dkaraush/tinyasr |
| Silero VAD (speech detection) | https://github.com/snakers4/silero-vad |
| Project documentation | [START-HERE.md](floating-voice-docs/START-HERE.md) |
| Licenses | [TinyASR, Apache 2.0](assets/licenses/tinyasr.txt) • [Silero VAD, MIT](assets/licenses/silero_vad.txt) |

## How it works

```
Microphone → Silero VAD (finds speech) → TinyASR (speech to text) → the open text field
```

## Built with

| Tool | Used for |
|---|---|
| Flutter, Dart | App screens |
| Kotlin | Voice keyboard, floating bubble, microphone |
| TinyASR, Silero VAD | Speech to text on the phone |
| Rust, C (JNI) | Building the speech engine and connecting it to the app |

## Requirements

Android 13 or newer, on a 64-bit ARM phone.

## Build

You need Flutter, the Android SDK, NDK `28.2.13676358` and Rust with the `aarch64-linux-android` target. The first command downloads the speech models and builds the engine.

```bash
bash tools/fetch_engine.sh
flutter build apk --debug --target-platform android-arm64
```

Wave Text is an independent app, not affiliated with Telegram, Hugging Face or Silero.
