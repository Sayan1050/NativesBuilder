#!/bin/bash
# usage: build.sh <submodule> <patch> <output name> <JNI prefix>
set -euo pipefail

root=$PWD
ndk=$(sed -nE "s/.*ndkVersion[ =]*[\"']([0-9.]+)[\"'].*/\1/p" app/build.gradle | head -n1)
export NDK_HOME="$ANDROID_HOME/ndk/${ndk:?ndkVersion not found}"
export MAKEFLAGS="-j$(nproc)" NDK_CCACHE=ccache

cd "app/src/main/$1"
git submodule update --init --recursive
git apply "$root/$2"
{ grep -rl JNI_VERSION_1_8 imgui-binding/src/main/native || true; } |
  xargs -r sed -i s/JNI_VERSION_1_8/JNI_VERSION_1_6/g
./gradlew imgui-binding:generateLibs -Denvs=android -Dlocal --no-daemon

for abi in arm64-v8a armeabi-v7a x86 x86_64; do
  so=$(find imgui-binding/build -name 'libimgui*.so' -path "*/$abi/*" -not -path '*/obj/*' -print -quit)
  install -D "${so:?no library for $abi}" "../jniLibs/$abi/$3"
  nm -D "../jniLibs/$abi/$3" | grep "$4" >/dev/null
done
