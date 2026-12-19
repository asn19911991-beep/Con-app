# Con Game Hub: implementation roadmap

## Goal

Evolve Con into a multi-provider game hub while preserving the existing Sony cloud-streaming implementation as an independent provider. The hub must not imply that a store purchase automatically grants cloud-streaming rights.

## Findings from the current source

- The project is an unofficial PlayStation Plus cloud client, not a general-purpose cloud host.
- Sony-specific authorization, entitlement checks, session creation and server allocation live in the existing SoleLogic/SoleCloud layers. Keep this flow isolated and unchanged while adding providers.
- The Android front end is a Java UI connected to the Swift/Rust core through JNI. The Android-facing state is serialized by `AndroidApp.picture()`; actions are dispatched through `Bridge.swift`.
- The README documents Android 9+ but only 64-bit ARM. The current Android build helper explicitly accepts `arm64-v8a` and `x86_64`; it rejects `armeabi-v7a`. Therefore the current build cannot be advertised as compatible with a 32-bit ARMv7-only phone.
- Con's current stream transport and decoder are not a drop-in replacement for the proprietary session, authentication and signaling systems of other cloud providers.

## Provider model

The future hub should represent each provider with explicit capabilities and a launch method:

| Provider | Initial integration | Streaming ownership |
|---|---|---|
| PlayStation / Con | Keep current Sony sign-in, entitlement and session flow | Existing Con streaming engine |
| NVIDIA GeForce NOW / GAME+ | Open the official provider app or supported official web entry; explain that only supported catalog titles are playable | Official provider app/service |
| Steam Link | Offer only as a local-PC option and clearly require a running, configured Steam host | Steam Link |
| Epic Games Store | Treat as a library/account source only when an authorized cloud provider supports the title | Authorized provider |

Do not scrape private APIs, impersonate official clients, collect provider passwords, or bypass subscriptions, licenses, regional availability, or game entitlements. A provider-specific SDK/API may be used only after its availability and terms are verified.

## Phased implementation

1. **Foundation (this change):** document provider boundaries, supported launch modes, and the ARMv7 build blocker.
2. **Hub UI:** add a separate provider/library destination without changing the existing Sony library or stream state machine.
3. **Official launch hand-off:** implement Android intents/deep links only for verified official app/package destinations, with a browser fallback and a clear unavailable state.
4. **Library sync:** add only documented OAuth/account-linking integrations. Never request or store Steam/Epic passwords in Con.
5. **Device compatibility:** investigate a separate ARMv7 toolchain and dependency build. Do not enable `armeabi-v7a` in the manifest until every native library, Swift runtime component, and Rust archive is built and tested for that ABI.
6. **Verification:** run unit tests, build all supported Android ABIs, install on Android 9, verify provider hand-off, and test that the existing Sony flow remains unchanged.

## Acceptance criteria

- Existing PlayStation functionality remains isolated and does not silently change.
- The hub never presents unsupported games as playable.
- External provider launch is clearly identified as an official app/service hand-off, not an in-app Con stream.
- Provider login credentials are never collected by Con.
- ABI support is declared only when a complete, tested APK exists for that ABI.
- No APK or successful device test is claimed until CI/build and device verification actually pass.
