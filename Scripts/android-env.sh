WORK="$(mkdir -p work && cd work && pwd)"
HOST_OS="$(uname -s)"
export ANDROID_NDK_HOME="${ANDROID_NDK_HOME:-$WORK/swift-toolchain/android-ndk-r30}"
if [ -z "${ANDROID_SDK:-}" ]; then
  ANDROID_SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [ -z "$ANDROID_SDK" ]; then
    if [ "$HOST_OS" = Darwin ]; then ANDROID_SDK="$HOME/Library/Android/sdk"
    else ANDROID_SDK="$HOME/Android/Sdk"; fi
  fi
fi
export ANDROID_SDK
if [ -n "${SWIFT:-}" ]; then
  :
elif [ -n "${SWIFT_ORG_TOOLCHAIN:-}" ]; then
  SWIFT="$SWIFT_ORG_TOOLCHAIN/usr/bin/swift"
elif [ -x "$HOME/Library/Developer/Toolchains/swift-latest.xctoolchain/usr/bin/swift" ]; then
  SWIFT="$HOME/Library/Developer/Toolchains/swift-latest.xctoolchain/usr/bin/swift"
else
  SWIFT="$(command -v swift 2>/dev/null || true)"
fi
ADB="${ADB:-$ANDROID_SDK/platform-tools/adb}"
if [ -n "${SWIFT_SDKS_DIR:-}" ]; then
  :
elif [ "$HOST_OS" = Darwin ]; then
  SWIFT_SDKS_DIR="$HOME/Library/org.swift.swiftpm/swift-sdks"
else
  SWIFT_SDKS_DIR="$HOME/.swiftpm/swift-sdks"
fi
export SWIFT_SDKS_DIR
SCRATCH="$WORK/sole-android-build"
android_abi() {
  ABI="$1"
  case "$ABI" in
    armeabi-v7a)
      ARCH=armv7
      RUST_TARGET=armv7-linux-androideabi
      TRIPLE=armv7-unknown-linux-android28
      NDK_ARCH=arm
      NDK_TARGET=armv7a-linux-androideabi
      ;;
    arm64-v8a)
      ARCH=aarch64
      RUST_TARGET=aarch64-linux-android
      TRIPLE=aarch64-unknown-linux-android28
      NDK_ARCH=aarch64
      NDK_TARGET=aarch64-linux-android
      ;;
    x86_64)
      ARCH=x86_64
      RUST_TARGET=x86_64-linux-android
      TRIPLE=x86_64-unknown-linux-android28
      NDK_ARCH=x86_64
      NDK_TARGET=x86_64-linux-android
      ;;
    *) echo "Unknown ABI $ABI (armeabi-v7a, arm64-v8a, x86_64)." >&2; exit 2 ;;
  esac
}
android_swift_sdk() {
  ANDROID_SWIFT_SDK="${ANDROID_SWIFT_SDK:-$("$SWIFT" sdk list 2>/dev/null | awk '/android/ { print $1 }' | tail -1)}"
  [[ -n "$ANDROID_SWIFT_SDK" ]] || { echo "No Swift SDK for Android is installed for $SWIFT. Install the matching Swift Android SDK bundle." >&2; exit 2; }
}
android_libraries() {
  export CON_SYSTEM=android
  export CON_ENGINE_LIB="${CON_ENGINE_LIB:-$WORK/engine-rust/$RUST_TARGET}"
  [[ -f "$CON_ENGINE_LIB/libcon_engine.a" ]] || { echo "No engine for Android $ABI: run Engine/build.sh $RUST_TARGET first." >&2; exit 2; }
  export CON_PLATFORM_LIB="${CON_PLATFORM_LIB:-$WORK/platform-rust/$RUST_TARGET}"
  local built
  for built in "$CON_PLATFORM_LIB/libcon_platform.a" "$CON_PLATFORM_LIB/libcon_android.a" "$CON_PLATFORM_LIB/libcon_android_check.a" \
      "$WORK/platform-rust/include/con_platform.h" "$WORK/platform-rust/include/con_android.h" "$WORK/platform-rust/include/con_android_check.h"; do
    [[ -f "$built" ]] || { echo "No platform code for Android $ABI ($built): run Platform/build.sh $RUST_TARGET first." >&2; exit 2; }
  done
}
android_runtime() {
  RUNTIME="$(ls -d "$SWIFT_SDKS_DIR"/*android*/swift-android/swift-resources/usr/lib/swift-$ARCH/android "$SWIFT_SDKS_DIR"/*android*/*/swift-android/swift-resources/usr/lib/swift-$ARCH/android 2>/dev/null | tail -1 || true)"
  [[ -f "$RUNTIME/libswiftCore.so" ]] || { echo "No Swift libraries for Android $ABI in the Swift SDK for Android." >&2; exit 2; }
  LIBCXX="$(ls -d "$ANDROID_NDK_HOME"/toolchains/llvm/prebuilt/* | head -1)/sysroot/usr/lib/$NDK_ARCH-linux-androideabi/libc++_shared.so"
  [[ -f "$LIBCXX" ]] || LIBCXX="$(ls -d "$ANDROID_NDK_HOME"/toolchains/llvm/prebuilt/* | head -1)/sysroot/usr/lib/$NDK_ARCH-linux-android/libc++_shared.so"
  [[ -f "$LIBCXX" ]] || { echo "No Android NDK libc++_shared.so for $ABI (looked under $ANDROID_NDK_HOME)." >&2; exit 2; }
}
android_device() {
  SERIAL="${ANDROID_SERIAL:-$("$ADB" devices | awk 'NR > 1 && $2 == "device" { print $1; exit }')}"
  [[ -n "$SERIAL" ]] && "$ADB" -s "$SERIAL" get-state > /dev/null 2>&1 || { echo "No Android device answers: connect one by USB with debugging allowed (ANDROID_SERIAL names one of several)." >&2; exit 2; }
}
adb() { "$ADB" -s "$SERIAL" "$@"; }
android_device_name() {
  echo "$(adb shell getprop ro.product.model | tr -d '\r'), Android $(adb shell getprop ro.build.version.release | tr -d '\r')"
}
