# Android 9 / ARMv7 compatibility status

## Device target

The intended device is a Samsung Galaxy J7 Prime 2 running Android 9 (API 28), with a 32-bit ARM userspace/ABI requirement. Android 9 itself is not the primary blocker: the existing Android check-app build uses API 28 as its minimum SDK.

## Confirmed repository blockers

These findings are from the current build scripts:

The initial repository lacked ARMv7 support in these places. The feature branch now contains preliminary mappings, but they have not yet been validated by a native ARMv7 build:
1. `Scripts/android-env.sh` maps `armeabi-v7a` to Rust `armv7-linux-androideabi`, Swift `armv7-unknown-linux-android28`, and the NDK ARM target.
2. `Engine/build.sh` now selects the NDK compiler name `armv7a-linux-androideabi28-clang` for that Rust target.
3. `Platform/build.sh` now configures the corresponding Cargo linker and includes the ARMv7 target in Android JNI/media/audio library builds.
4. `Scripts/build-shared-android.sh` uses the ABI mapping and still requires the actual Swift SDK runtime to be present.
5. `Scripts/build-android-check-app.sh` accepts an ABI argument; ARMv7 can be selected with `Scripts/build-android-check-app.sh armeabi-v7a`.
6. `Scripts/check-android-library.py` recognizes ARMv7 and checks the NDK's `arm-linux-androideabi` system-library directory.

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

## Latest CI evidence (2026-12-19)

- `50461835661` on commit `f98ca112`: **passed**. It validated build-script syntax, Linux ABI mapping, Swift Android SDK runtime-path discovery with a nested artifact-bundle layout, NDK `libc++_shared.so` discovery, and compilation of all Android Java sources. [Workflow run](https://github.com/asn19911991-beep/Con-app/actions/runs/50461835661).
- `50461827137` on the preceding commit `b4e2ebac`: **failed** in the synthetic runtime-path test because its fixture did not match the nested SDK layout. The fixture/path correction is present in `f98ca112`; the later run above passed. [Earlier workflow run](https://github.com/asn19911991-beep/Con-app/actions/runs/50461827137).
- These are environment and Java checks only. They are not evidence of a real Rust/Swift ARMv7 compile or a device-ready APK.

## ABI verification added (2026-12-19)

- `Scripts/check-android-abi.py` inspects every staged `.so` file using the NDK `llvm-readelf -h` and checks the ELF class and machine for the selected Android ABI.
- `Scripts/build-android-check-app.sh` runs this verification on the staged native libraries before APK assembly and signing. A mismatched ARM32/ARM64 library now stops packaging with a file-specific error.
- The CI workflow includes a positive ARMv7 fixture and a negative ARM64 mismatch fixture. The first test attempt exposed an incorrectly escaped newline in the fake ELF-header output; that test fixture was corrected in commit `e7395941`. The corrected workflow run is pending.
- This verifier is a packaging guard, not proof that the native libraries themselves compile or run on the target phone.

## Current status

- Android API 28 minimum: configured in the existing check-app build.
- Swift Android ARMv7 target: documented upstream; exact project SDK runtime still unverified.
- ARMv7 build-script mappings: **added on the feature branch**.
- CI: **passed** for shell/Python syntax, Linux Android environment mapping (Rust/Swift/NDK ABI values), and Android Java compilation. This CI job does not compile Rust or Swift native libraries.
- Linux host paths: **added** for the Swift SDK root, Android SDK, Swift executable override, and APK asset packaging.
- Platform build tool lookup: includes the Android NDK's `llvm-nm` on Linux.
- Exact Swift SDK ARMv7 runtime, Rust target availability, NDK native link, and full native dependency compatibility: **not yet verified**.
- ARMv7 APK: **not produced**.
- Physical-device installation test: **not performed**.

Do not advertise this branch or its APK as ARMv7-compatible until all gates above pass.
