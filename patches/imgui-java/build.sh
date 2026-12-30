#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$ROOT/app/src/main/imgui-java"

NDK_VERSION="$(sed -nE "s/.*ndkVersion[ =]*[\"']([0-9.]+)[\"'].*/\1/p" "$ROOT/app/build.gradle" | head -n1)"
: "${NDK_VERSION:?ndkVersion not found in app/build.gradle}"
export NDK_HOME="$ANDROID_HOME/ndk/$NDK_VERSION"
[ -d "$NDK_HOME" ] || "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "ndk;$NDK_VERSION"

command -v ant >/dev/null || { sudo apt-get update && sudo apt-get install -y ant; }

git -C "$SRC" apply --verbose "$ROOT/patches/imgui-java/android.patch"
(cd "$SRC" && ./gradlew imgui-binding:generateLibs -Denvs=android -Dlocal --no-daemon)

for abi in arm64-v8a armeabi-v7a x86 x86_64; do
  install -D "$SRC/imgui-binding/build/libsNative/android/$abi/libimgui-java64.so" \
    "$ROOT/app/src/main/jniLibs/$abi/libimgui-java64.so"
done
