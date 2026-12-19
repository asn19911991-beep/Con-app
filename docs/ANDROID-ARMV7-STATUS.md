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
6. `Scripts/check-android-library.py` has an ABI-to-architecture lookup containing only `arm64-v8a` and `x86_64`; it also assumes the NDK library directory follows the same architecture string.

## Swift toolchain finding (2026-12-19)

The earlier assumption that Swift Android support excludes ARM32 was too broad. Current Swift Android documentation lists the ARM32 target triple `armv7-unknown-linux-android`, and Swift's Android target support includes `armv7`. This establishes that ARMv7 is a supported Swift target in principle; it does not yet prove that this repository's installed Swift 6.4 SDK artifact contains every required ARMv7 runtime library. The exact SDK bundle still needs inspection during a real build.

References:
- https://docs.swift.org/latest/documentation/swiftandroid/gettingstarted/
- https://github.com/swiftlang/swift/blob/main/docs/Android.md

## Why a manifest-only change is unsafe

Adding `armeabi-v7a` to an APK or changing an ABI label does not convert native binaries. The engine archive, platform archives, `libConShared.so`, Swift runtime, C++ runtime and any other bundled native libraries must all be genuine 32-bit ARMv7 binaries. Otherwise Android will reject the library load or the app will fail at startup.

## Next engineering gate

- Inspect the exact Swift 6.4 Android SDK artifact used by this project and verify its ARMv7 runtime directory and libraries.
- Add the correct Rust target (`armv7-linux-androideabi`), NDK ARMv7 clang target mapping, linker settings and ABI mapping consistently across Engine, Platform and shared-library scripts.
- Update the native-library verifier to understand ARMv7 ELF and NDK system-library paths.
- Build the engine, platform JNI/media/audio libraries, shared Swift code and every runtime dependency for that ABI.
- Inspect every packaged `.so` with ELF tools and verify it is ELF32 / ARM.
- Build and sign the APK, inspect its APK ABI contents, then install and launch it on a physical Android 9 ARMv7 device.

## Current status

- Android API 28 minimum: configured in the existing check-app build.
- Swift Android ARMv7 target: documented upstream; exact project SDK runtime still unverified.
- Con Android ARMv7: **not supported by the current repository build scripts**.
- ARMv7 APK: **not produced**.
- Physical-device installation test: **not performed**.

Do not advertise this branch or its APK as ARMv7-compatible until all gates above pass.
