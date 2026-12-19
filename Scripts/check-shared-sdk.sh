#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
SDK="${SWIFT_SDK:-aarch64-swift-linux-musl}"
if [ -n "${SWIFT:-}" ]; then
  :
elif [ -n "${SWIFT_ORG_TOOLCHAIN:-}" ]; then
  SWIFT="$SWIFT_ORG_TOOLCHAIN/usr/bin/swift"
elif [ -x "$HOME/Library/Developer/Toolchains/swift-latest.xctoolchain/usr/bin/swift" ]; then
  SWIFT="$HOME/Library/Developer/Toolchains/swift-latest.xctoolchain/usr/bin/swift"
else
  SWIFT="$(command -v swift 2>/dev/null || true)"
fi
[[ -x "$SWIFT" ]] || { echo "No swift.org compiler found at $SWIFT. See docs/BUILD.md."; exit 2; }
[[ -n "$("$SWIFT" sdk list 2>/dev/null)" ]] || { echo "No Swift SDK is installed for the swift.org compiler. See docs/BUILD.md."; exit 2; }
[[ -f work/platform-rust/include/con_platform.h ]] || { echo "No C interface of the platform code: run Platform/build.sh (any target) first."; exit 2; }
SCRATCH=work/sole-linux-build
ANDROID_SWIFT_SDK=""
if [[ "$SDK" == *android* ]]; then
  export ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-$(cd work/swift-toolchain 2>/dev/null && pwd)/android-ndk-r30}"
  [[ -d "$ANDROID_NDK_HOME" ]] || { echo "No Android NDK at $ANDROID_NDK_HOME. See docs/BUILD.md."; exit 2; }
  ANDROID_SWIFT_SDK="${ANDROID_SWIFT_SDK:-$("$SWIFT" sdk list 2>/dev/null | awk '/android/ { print $1 }' | tail -1)}"
  [[ -n "$ANDROID_SWIFT_SDK" ]] || { echo "No Swift SDK for Android is installed."; exit 2; }
  SCRATCH=work/sole-android-build
fi
for module in SoleCore SoleCloud SoleEngine SoleLogic; do
  if [[ -n "$ANDROID_SWIFT_SDK" ]]; then
    if ! output=$("$SWIFT" build --swift-sdk "$ANDROID_SWIFT_SDK" --triple "$SDK" --target "$module" --scratch-path "$SCRATCH" 2>&1); then
      echo "$output" | grep "error:" | sort -u | head -40
      echo "$module does not compile for $SDK"
      exit 1
    fi
  elif ! output=$("$SWIFT" build --swift-sdk "$SDK" --target "$module" --scratch-path "$SCRATCH" 2>&1); then
    echo "$output" | grep "error:" | sort -u | head -40
    echo "$module does not compile for $SDK"
    exit 1
  fi
done
echo "The shared modules compile for $SDK."
