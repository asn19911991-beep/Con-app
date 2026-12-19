# Android 9 / ARMv7 compatibility status

## Device target

The intended device is a Samsung Galaxy J7 Prime 2 running Android 9 (API 28), with a 32-bit ARM userspace/ABI requirement. Android 9 itself is not the primary blocker: the existing Android check-app build uses API 28 as its minimum SDK.

## Confirmed repository blockers

These findings are from the current build scripts:

1. `Scripts/android-env.sh` maps only `arm64-v8a` to `aarch64` and `x86_64` to `x86_64`. Any other ABI exits with an "Unknown ABI" error.
2. `Engine/build.sh` default Android targets are `aarch64-linux-android` and `x86_64-linux-android`; there is no `armv7-linux-androideabi` target in the configured target list.
3. `Platform/build.sh` uses the same two Android targets. Its Android libraries (JNI/media/audio) must be built for the exact same target as the engine.
4. `Scripts/build-shared-android.sh` selects its Swift SDK triple from the ABI mapping and checks for architecture-specific Swift runtime libraries. No ARMv7 mapping/runtime path is configured.
5. `Scripts/build-android-check-app.sh` currently hard-codes `arm64-v8a` when building and packaging the native shared library and Swift runtime.

## Why a manifest-only change is unsafe

Adding `armeabi-v7a` to an APK or changing an ABI label does not convert native binaries. The engine archive, platform archives, `libConShared.so`, Swift runtime, C++ runtime and any other bundled native libraries must all be genuine 32-bit ARMv7 binaries. Otherwise Android will reject the library load or the app will fail at startup.

## Next engineering gate

Before enabling ARMv7 in the app:

- Confirm that the exact Swift 6.4 Android SDK/toolchain used by this project supports a 32-bit ARM Android target and supplies its standard libraries.
- Add a consistent Rust target, NDK clang/linker configuration and ABI mapping only after toolchain support is confirmed.
- Build the engine, platform JNI/media/audio libraries, shared Swift code and every runtime dependency for that ABI.
- Inspect every packaged `.so` with ELF tools and verify it is ELF32 / ARM.
- Build and sign the APK, inspect its APK ABI contents, then install and launch it on a physical Android 9 ARMv7 device.

## Current status

- Android API 28 minimum: configured in the existing check-app build.
- ARMv7: **not supported by the current build scripts**.
- ARMv7 APK: **not produced**.
- Physical-device installation test: **not performed**.

Do not advertise this branch or its APK as ARMv7-compatible until all gates above pass.
