#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
. Scripts/android-env.sh

ABI=armeabi-v7a
android_abi "$ABI"

command -v rustup >/dev/null || { echo "rustup is required." >&2; exit 2; }
command -v cargo >/dev/null || { echo "cargo is required." >&2; exit 2; }
command -v python3 >/dev/null || { echo "Python 3 is required." >&2; exit 2; }
if ! command -v sips >/dev/null 2>&1; then
  python3 -c 'from PIL import Image' 2>/dev/null || {
    echo "ImageMagick's sips (macOS) or Python Pillow is required for APK icon generation." >&2
    exit 2
  }
fi
[[ -x "$SWIFT" ]] || { echo "Swift.org toolchain not found at $SWIFT. Set SWIFT_ORG_TOOLCHAIN." >&2; exit 2; }
[[ -d "$ANDROID_NDK_HOME/toolchains/llvm" ]] || { echo "Android NDK r30 not found at $ANDROID_NDK_HOME. Set ANDROID_NDK_HOME." >&2; exit 2; }

echo "== Building Con engine for $RUST_TARGET"
Engine/build.sh "$RUST_TARGET"
echo "== Building Con Android platform libraries for $RUST_TARGET"
Platform/build.sh "$RUST_TARGET"
echo "== Building Swift shared library for $ABI"
Scripts/build-shared-android.sh "$ABI"
echo "== Packaging Android 9 check app for $ABI"
Scripts/build-android-check-app.sh "$ABI"

echo
echo "ARMv7 APK ready: $WORK/android/$ABI/con-check.apk"
echo "Install/test with: CON_ANDROID_ABI=$ABI Scripts/run-android-check-app.sh"
