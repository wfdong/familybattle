# Family Battle V1.0 release checklist

The candidate is version **1.0.0**, local build **1**. Keep `com.roger.familybattle`, the existing Apple Team and signing settings, iOS 15.0, and portrait iPhone and iPad support. Full Game is the non-consumable `com.roger.familybattle.fullgame`. AUD 2.99 is the Australian target. The paywall uses StoreKit's localized price.

Use the [submission compliance checklist](APP_STORE_COMPLIANCE.md) for the privacy manifest, draft App Store answers, public URLs and remaining signed-build checks.

The [final review](V1_RELEASE_REPORT.md) returned **CONDITIONAL PASS**. The local build uses the current preset’s Team, which differs from the older RC Release export. Confirm the correct Team against the App Store Connect app record before signing.

## Build and signing

1. In App Store Connect, verify the highest uploaded build number for version 1.0.0. The local records do not establish upload history. Use build 1 for the first upload of this version or export with a higher `IOS_BUILD_NUMBER` when needed. [View builds and metadata](https://developer.apple.com/help/app-store-connect/manage-builds/view-builds-and-metadata/)
2. From the repository root, export fresh Debug and Release projects to separate folders. The script requires the existing local iOS preset and Godot 4.7.2 with matching templates.

   ```sh
   IOS_BUILD_NUMBER=1 ./family-battle/scripts/export_ios.sh debug "$PWD/family-battle/build/v1.0-rc-debug/FamilyBattle.xcodeproj"
   IOS_BUILD_NUMBER=1 ./family-battle/scripts/export_ios.sh release "$PWD/family-battle/build/v1.0-rc-release/FamilyBattle.xcodeproj"
   ```

3. Open the generated Release project. In **Signing & Capabilities**, verify the existing bundle identifier, Team and automatic signing. Use the team's distribution identity and provisioning. Keep the **FamilyBattle → Archive** action on **Release** and select **Any iOS Device (arm64)**. For device Sandbox testing open the Debug project and leave **Run → Options → StoreKit Configuration** at **None**.
4. Choose **Product → Archive**. In Organizer, inspect the version, build number, signing and included capabilities. Generate the privacy report and compare its reasons and data declarations against the signed archive and actual app behavior. Confirm that the no-camera, no-microphone and no-photo-library product behavior is reflected in Xcode's validation results. Review the currently applicable SDK requirement again on upload day. [Preparing for distribution](https://developer.apple.com/documentation/xcode/preparing-your-app-for-distribution) · [Apple minimum requirements](https://developer.apple.com/support/upcoming-requirements/)
5. Run Organizer validation after signing. Confirm the distribution configuration and build number before any separately authorized TestFlight upload. Keep build products and signing material out of Git.

## App Store Connect and assets

- Confirm the app record, In-App Purchase capability, Paid Apps Agreement, banking and tax, product localization and availability. Check AUD 2.99 in the intended storefront. Confirm Family Sharing policy and prepare purchase review notes and the required review image. [In-App Purchase setup](APP_STORE_CONNECT_IAP.md)
- Enter the reviewed [screenshots](../marketing/app_store/v1.0/README.md) and [metadata](APP_STORE_METADATA.md), and replace the public support and policy placeholders with verified HTTPS URLs. Confirm App Privacy, the age rating and the separate Kids Category decision in App Store Connect. [App Store submission guidance](https://developer.apple.com/app-store/submitting/) · [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- Compare the signed archive with the audited file metadata and elapsed timing reason codes. Confirm Apple’s treatment of the unused `statvfs` import in the Godot template during validation. [Current privacy audit](PRIVACY_AUDIT.md)

## Device and TestFlight acceptance

- The V0.9 user report confirmed a physical Apple Sandbox purchase, fully offline cold launch after purchase, and 12 of 12 offline entitlement checks. No separate iPhone or iPad outcomes were supplied. Repeat the core flows on signed V1.0 builds on both devices and record OS, model, storefront, and result. [V0.9 record](MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint)
- On an unpurchased Sandbox account, check offline free startup, four free games, Quick Cup, protected cards, localized price, cancellation and unavailable-store handling. After purchase, verify unlock in place and an offline cold launch. Update over V0.9 and verify saved cup progress and replay.
- Verify Restore Purchases with an existing purchase, after reinstall and across devices. Verify isolation between purchased and unpurchased accounts, pending approval, refund or revocation, and Family Sharing if enabled. Check parental gate, Home card order and VoiceOver on both devices.
- After signing and a separately authorized internal TestFlight upload, check install, upgrade, StoreKit Sandbox purchase and restore, offline cold launch, and recorded iPhone and iPad results. Production App Store purchases and App Review remain separate.
