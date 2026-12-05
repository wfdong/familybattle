# Family Battle 1.0.0 release candidate

**Status:** Ready for App Store asset and metadata preparation. Before TestFlight upload, confirm the build number, sign and validate the distribution archive, and resolve the privacy audit items below. The candidate keeps the approved V0.9 gameplay, monetisation and Home card order.

This records the original RC build. The [final review](V1_RELEASE_REPORT.md) covers the fresh unsigned build, completed local assets, narrowed privacy manifest and remaining release gates.

## Version and exports

| Setting | Verified value |
| --- | --- |
| Baseline | `v0.9.0` at `25fb1af4a9120d6326b5c5f31c3e226b2e8ce20b` |
| Marketing version and local build | 1.0.0, build 1 |
| Bundle and product | `com.roger.familybattle` and `com.roger.familybattle.fullgame` |
| Engine and build tools | Godot 4.7.2, Xcode 26.6 (17F113), iPhoneOS SDK 26.5 |
| Device target | arm64, iOS 15.0, portrait iPhone and iPad |
| Signing | Existing Team and automatic signing settings preserved. Local compilation and Archive ran unsigned. |

The installed toolchain meets Apple's current Xcode 26 and iOS 26 SDK minimum. The iOS 15.0 deployment target also meets the currently applicable target floor. Apple has announced an iOS 27 SDK requirement beginning in April 2027. Local Organizer history showed one earlier Family Battle archive, version 0.8.0. No matching 1.0.0 archive was present there. App Store Connect upload history is unavailable, so confirm build 1 is usable or re-export with a higher build number. [Current Apple requirements](https://developer.apple.com/support/upcoming-requirements/) · [Apple submission guidance](https://developer.apple.com/app-store/submitting/) · [Build history](https://developer.apple.com/help/app-store-connect/manage-builds/view-builds-and-metadata/)

Commands from the repository root:

```sh
IOS_BUILD_NUMBER=1 ./family-battle/scripts/export_ios.sh debug "$PWD/family-battle/build/v1.0-rc-debug/FamilyBattle.xcodeproj"
IOS_BUILD_NUMBER=1 ./family-battle/scripts/export_ios.sh release "$PWD/family-battle/build/v1.0-rc-release/FamilyBattle.xcodeproj"
```

| Artifact | Result and size |
| --- | --- |
| `family-battle/build/v1.0-rc-debug/FamilyBattle.xcodeproj` | Unsigned Debug built. App bundle contains 104,135,644 bytes. |
| `family-battle/build/v1.0-rc-release/FamilyBattle.xcodeproj` | Unsigned Release built. App bundle contains 87,871,620 bytes. |
| `family-battle/build/v1.0-rc-release/FamilyBattle-1.0.0-1-unsigned.xcarchive` | Xcode Archive succeeded. Archive contains 87,562,941 bytes. |
| Resource pack | 421,620 bytes in both unsigned builds. |

Sizes sum local file contents. App Store thinning, compression and signing can change download and installation sizes. The Release scheme's Archive action uses Release, and its Run scheme has no local StoreKit configuration. [Signing and Archive steps](V1_RELEASE_CHECKLIST.md#build-and-signing)

## Validation

- Headless and foreground macOS Godot each passed all 1,210 checks with zero failures, including every V0.9 baseline check. Earlier graphical attempts lost foreground focus. The foreground rerun completed with empty stderr. Headless import, 120-frame startup and `git diff --check` passed.
- Standard Air Hockey and Sumo passed 1,456 and 1,560 scenarios, respectively. Family Mode passed 1,200 scenarios per solver and 3,600 Air Hockey pursuit scenarios. Existing AI simulations include all 4,520 oracle-checked Hard Tic Tac Toe turns and 9,040 Super Help hint decisions.
- All 30 tournament configurations and 157 orchestration scenarios passed. A separate seven-phase recovery probe used six forced exits and left the production rename operation uninterrupted. A cup saved by the tagged V0.9 build resumed and finished under V1.0 with its existing sequence, attempt and standings.
- All six Swift policy tests passed. The GDExtension smoke test passed dispatch and UTF-8 return using the current C bridge and a test transport. Production package inspection found the native StoreKit framework and registration symbol, the expected product ID and all six game scenes. Test resources, mock providers, local StoreKit configurations and the editor stub were excluded in both device packs.
- Both Xcode-local simulator probes passed using the unchanged native bridge and isolated test hosts. Debug loaded the product, delivered and finished a verified local purchase, and removed access after the verified refund. Release rejected a verified Xcode-local transaction. The hosts emitted the previously documented Godot teardown errors after the assertions passed. Those errors also reproduced in a V0.8 control build.
- The V0.9 release checkpoint recorded a user-confirmed physical Apple Sandbox purchase, all 12 offline entitlement checks, and a fully offline cold launch with Full Game still available. V1.0 physical acceptance remains open. [V0.9 acceptance record](MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint)

Unverified data and pending purchase results cannot grant Full Game. The unchanged bridge checks bundle, product, type and StoreKit environment, acknowledges entitlement delivery before finishing, and handles duplicate delivery idempotently. Restore is user-initiated, pricing comes from `Product.displayPrice`, and revocation is applied when verified entitlement information reaches the device. Gameplay and save files stay local.

## Privacy, permissions and logging

The entries below describe the original candidate. The [subsequent production privacy audit](PRIVACY_AUDIT.md) records the narrowed manifest, on-device sensor processing and offline policy in the fresh candidate.

- The built bundle contains `PrivacyInfo.xcprivacy`, with tracking disabled and no collected-data or tracking-domain entries. The native bridge sends status, product price and a process-local ticket to Godot. Its source has no transaction, receipt, account or payment credential logging and no analytics or app backend SDK.
- The existing Godot preset emits file timestamps (DDA9.1 and C617.1), system boot time (35F9.1) and disk space (E174.1 and 85F4.1). The executable imports file-stat, monotonic-clock and filesystem capacity APIs. The app uses app-container files for settings and cups and a monotonic clock for gameplay. This audit found no app feature that displays timestamps or disk capacity. Verify the inherited declarations against the final Godot template and its actual call paths, especially DDA9.1 and E174.1, before submitting. This candidate adds no reasons. Use the signed archive privacy report and Apple validation before completing the App Privacy answers. [Apple required-reason API guidance](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- The candidate export removes the template's empty camera, microphone and photo-library purpose strings. Project source supplies no feature that requests those resources. The executable still links system audio support for effects and carries stock Godot audio code. Confirm Organizer validation of protected-resource references before any upload. The source entitlements file is empty and the unsigned archive does not establish effective distribution entitlements. [Apple protected-resource guidance](https://developer.apple.com/documentation/uikit/requesting-access-to-protected-resources)
- The exported AppIcon master matches the approved 1024-pixel PNG byte for byte. The built apps include the compiled asset catalog. No signing certificate, Team setting or local preset was changed.

## Open release items

- App Store Connect build-number confirmation, signed distribution archive, Organizer validation, privacy manifest rationale and App Privacy answers, store assets and metadata, and Kids Category and App Review decisions.
- Separate signed V1.0 outcomes for physical iPhone and iPad, including V0.9 upgrade, VoiceOver, localized prices, restoration after reinstall and across devices, unpurchased-account isolation, pending approval, refund, and Family Sharing if applicable. Internal TestFlight and production purchases remain open. [Release checklist](V1_RELEASE_CHECKLIST.md)
