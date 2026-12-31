#!/bin/bash
# Fetches the pinned TinyASR source and speech models, then builds the engine for Android arm64.
# Development time only. The app itself never downloads anything.
set -euo pipefail
cd "$(dirname "$0")/.."

ENGINE_REV=c2e03f26442ab2e4b9e14c3919a85eede2f86d84
MODEL_REV=0b8ad96c026b90e3d47e20fa2b3d7b0c87a68239
SRC=third_party/tinyasr
ASSETS=android/app/src/main/assets/asr
JNI=android/app/src/main/cpp/lib/arm64-v8a

if [ ! -d "$SRC/.git" ]; then
  git clone -q --depth 1 --filter=blob:none --sparse https://github.com/dkaraush/tinyasr "$SRC"
fi
if [ "$(git -C "$SRC" rev-parse HEAD)" != "$ENGINE_REV" ]; then
  git -C "$SRC" fetch -q --depth 1 origin "$ENGINE_REV"
  git -C "$SRC" checkout -q "$ENGINE_REV"
fi
git -C "$SRC" sparse-checkout set include src

# Android's build tools silently unpack assets that end in .gz, so models are stored as .gzip.
mkdir -p "$ASSETS"
while read -r name bytes sha; do
  out="$ASSETS/${name%.gz}.gzip"
  if [ ! -f "$out" ]; then
    curl -fsSL --retry 3 -o "$out.part" "https://huggingface.co/TelegramMessenger/TinyASR/resolve/$MODEL_REV/models/$name"
    mv "$out.part" "$out"
  fi
  [ "$(stat -f%z "$out" 2>/dev/null || stat -c%s "$out")" = "$bytes" ] || { echo "Wrong size: $name"; exit 1; }
  [ "$(shasum -a 256 "$out" | cut -d' ' -f1)" = "$sha" ] || { echo "Wrong checksum: $name"; exit 1; }
done < tools/models.txt
cp tools/models.txt "$ASSETS/models.txt"

SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
NDK="$SDK/ndk/28.2.13676358"
HOST="$(ls "$NDK/toolchains/llvm/prebuilt" | head -1)"
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER="$NDK/toolchains/llvm/prebuilt/$HOST/bin/aarch64-linux-android28-clang"
(cd "$SRC" && cargo build --release --features c-api --target aarch64-linux-android)
mkdir -p "$JNI"
cp "$SRC/target/aarch64-linux-android/release/libtinyasr.a" "$JNI/"
cp "$SRC/include/tinyasr.h" android/app/src/main/cpp/
echo "Engine and models are ready."
