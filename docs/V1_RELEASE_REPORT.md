# Family Battle V1.0 final release review

**Readiness: CONDITIONAL PASS.** The local candidate is **1.0.0, build 1**. The signed V1.0 Apple Sandbox and TestFlight acceptance record is still open. The fresh archive is unsigned and the locally selected Apple Team differs from an earlier RC Release export. Confirm the owning team, public URLs, Apple compliance validation and build-number availability in App Store Connect before distributing.

## Baseline and product

The checked-out commit and stable tag `v0.9.0` both resolve to `25fb1af4a9120d6326b5c5f31c3e226b2e8ce20b`. A fresh temporary checkout from that tag passed all 1,210 checks. Both V1.0 runs preserved those exact passing check names and repeat counts and added the five existing V1.0 privacy and notices checks. This review added no runtime changes or tests.

| Feature | Verified result |
| --- | --- |
| Home order | Tap Battle, Air Hockey, Tic Tac Toe, Fishing Battle, Reaction Battle, Sumo Battle. Locked cards open the grown-up gate. An entitlement update removes locks in place and preserves card order and focus sequence. |
| Free Edition | The first four titles include every existing mode and difficulty. Quick Cup selects three distinct titles from that pool. |
| Full Game | Unlocks Reaction Battle, Sumo Battle, Family Cup and Grand Cup, and expands Quick Cup to six eligible titles. Access changes preserve saved sequences and progress. |
| Commerce | One StoreKit non-consumable, `com.roger.familybattle.fullgame`. Display price comes from StoreKit. AUD 2.99 is the intended Australian price point, which requires App Store Connect confirmation. |
| Product scope | Offline same-device gameplay with no ads, subscriptions, login, or developer-operated gameplay backend. |

## Fresh local validation

| Suite | Result |
| --- | --- |
| Godot 4.7.2 headless and native macOS | **1,215 passed and 0 failed in each run**. Production-scene integration covered the six games, gameplay, monetisation, Settings, navigation and replay. Headless import and 120-frame startup passed. |
| Physics | Air Hockey 1,456 standard, Sumo 1,560 standard, 1,200 Family Mode scenarios per solver, and 3,600 two-paddle Air Hockey pursuit scenarios with zero validation failures. Pursuit produced 350 legal goals and 3,250 neutral recoveries in that targeted extreme-condition fixture. |
| AI | The seeded benchmark output matched the freshly executed V0.9.0 baseline. The Hard Tic Tac Toe oracle passed all 4,520 Computer turns and Super Help passed all 9,040 hint decisions. |
| Tournament and persistence | All 30 configurations and 157 orchestration scenarios passed, including production scenes across the six games. The seven-phase recovery fixture passed through six forced macOS process exits. It included a truncated temporary save and did not interrupt the production rename itself. |
| Native commerce and transport | Six Swift policy checks passed, and a rebuilt C bridge passed GDExtension dispatch and UTF-8 drain. The Godot AppleProvider and commerce suites passed ownership, cancellation, pending, restore, revocation, account-state and mock-boundary cases. |
| Xcode-local StoreKit on iOS 18.4 Simulator | **2 passed, 0 failed** in isolated fresh Debug and Release exports using the existing test fixtures. Debug loaded the configured non-consumable and localized test price, delivered verified ownership, finished after acknowledgment, and revoked access after the verified test refund. Release rejected a verified Xcode-local transaction. Both hosts reproduced the previously documented Godot teardown errors after the assertions passed. |
| Whitespace and assets | `git diff --check` passed. The image validator checked all 17 public PNGs, the separate pixel-identical review shot and the source inventory. |

## Production export

`family-battle/build/v1.0-final-review/FamilyBattle-unsigned.xcarchive` was built with Xcode 26.6 (17F113), iPhoneOS SDK 26.5 and Godot 4.7.2. It targets iOS 15.0 and contains an arm64 portrait app for iPhone and iPad. These versions meet the applicable December 2026 submission floors. Recheck the upload-day requirements, including Apple’s announced April 2027 SDK change. [Apple current requirements](https://developer.apple.com/support/upcoming-requirements/) · [Apple upcoming submission requirements](https://developer.apple.com/app-store/submitting/)

The fresh generated Xcode project uses `com.roger.familybattle` and automatic signing. Its Team matches the current ignored local preset, the V0.9 checkpoint exports and the V1.0 privacy exports. The older `v1.0-rc-release` and `ios-sandbox-v0.9.0` generated projects use a different Team. This review preserved the current preset and left the archive unsigned. Confirm the actual owning team and its provisioning for the distribution build using the App Store Connect record. Build 1 is locally verified and its uniqueness requires the App Store Connect build history.

The production icon’s opaque sRGB 1024-pixel master matched the generated icon byte-for-byte. The compiled asset catalog contains AppIcon. The executable links Apple StoreKit and contains the bridge registration and configured product ID. Inspection of 183 PCK entries confirmed the six game scenes and offline policy. Mock providers, tests, the editor stub binary, local StoreKit configuration, staging observer and marketing resources were excluded. The production scheme archives Release and contains no local StoreKit configuration. Release Swift policy accepts verified Production and Sandbox results and rejects Xcode-local transactions.

## User-reported acceptance

The V0.9 user report confirms a real Apple Sandbox purchase on a physical device and all 12 offline entitlement checks, including a fully offline cold launch. It did not identify which device type was used. No separate V1.0 manual report was supplied. [V0.9 evidence](MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint)

| Item | V0.9 evidence | V1.0 result |
| --- | --- | --- |
| Physical iPhone installation | Device type unspecified | Unconfirmed |
| Physical iPad installation | Device type unspecified | Unconfirmed |
| Real Apple Sandbox purchase | User-confirmed PASS on a physical device | Unconfirmed |
| Purchase cancellation | Unconfirmed | Unconfirmed |
| Purchased entitlement, offline cold launch | User-confirmed PASS on a physical device | Unconfirmed |
| Cross-device restoration | Unconfirmed | Unconfirmed |
| Restoration after reinstall | Unconfirmed | Unconfirmed |
| Unpurchased account isolation | Unconfirmed | Unconfirmed |
| Pending approval or Ask to Buy | Unconfirmed | Unconfirmed |
| Sandbox refund and revocation | Unconfirmed | Unconfirmed |
| Family Sharing | Unconfirmed | Applicability and result unconfirmed |
| VoiceOver on iPhone and iPad | Unconfirmed | Unconfirmed |
| TestFlight installation | Unconfirmed | Unconfirmed |
| TestFlight purchase | Unconfirmed | Unconfirmed |
| TestFlight restore | Unconfirmed | Unconfirmed |
| TestFlight offline entitlement | Unconfirmed | Unconfirmed |

## App Store assets and compliance

- Reviewed the iPhone and iPad contact sheets and separate IAP screenshot. The upload sets are eight 1206 × 2622 medium iPhone images and eight 2064 × 2752 iPad images, with one alternate opener for the same iPhone slot. The eight revised iPhone PNGs had a fully opaque alpha channel, which Apple disallows. Removed it and verified exact decoded pixel equality for all eight. The campaign uses actual simulator app imagery with legible captions and clear paid-content distinctions. The separate 1320 × 2868 IAP image depicts the actual paywall with identical decoded pixels to its raw source. Its price comes from Xcode-local StoreKit. [Asset order and provenance](../marketing/app_store/v1.0/README.md) · [Apple screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
- The English listing conforms to limits. The name is 29 characters, subtitle 26, promotional text 160, description 755 and keywords 86 UTF-8 bytes. The description reflects the frozen access matrix. Games with Family and Casual is the category recommendation. The age guide discloses cartoon Sumo contact and repeatable contests. Kids Category remains unselected. Formal accessibility labels remain pending native device common-task testing. [Metadata](APP_STORE_METADATA.md) · [Age-rating guide](AGE_RATING_GUIDE.md) · [App Review Notes](APP_REVIEW_NOTES.md)
- The public Support and Privacy Policy URL fields are placeholders, so URL availability remains unverified. Static pages and the offline Settings policy are prepared. BITCRAFT LABS must provide public HTTPS destinations, public support contact, effective date, and private reviewer contact details. Confirm the actual website and support processing, the proposed Data Not Collected answer, launch-territory and child-directed obligations, and export compliance for the Godot cryptography. [Privacy audit](PRIVACY_AUDIT.md) · [Compliance checklist](APP_STORE_COMPLIANCE.md)
- The fresh archive’s root manifest passed plist lint and contains `C617.1` for app-container metadata and `35F9.1` for in-app elapsed time. Tracking is false, with no tracking domains or collection types declared. The template still links `statvfs`, with no supported runtime disk-capacity use identified. Verify the signed archive and Apple validation. Resolve any flagged API with evidenced use or a template that omits that capability. [Apple required-reason guidance](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)

## Submission and Git handoff

1. Confirm the owning Team, distribution provisioning and highest uploaded build number in App Store Connect. Re-export with an available `IOS_BUILD_NUMBER`, sign, generate the archive privacy report and run Organizer validation.
2. Publish the authorized support and privacy pages, verify the live HTTPS URLs and enter final metadata, App Privacy, age rating, reviewer contact and export compliance answers. Confirm agreements, product status, localization, price point and Family Sharing decision. Attach the Full Game IAP and separate review screenshot.
3. Complete the signed physical iPhone and iPad Sandbox matrix. With separate authorization, upload for internal TestFlight and record installation, purchase, restoration and offline entitlement before submission.
4. Once every required acceptance gate passes, commit the release files and create the local `v1.0.0` tag. This review created neither. Git HEAD remains at the V0.9 stable hash. Generated builds and local signing/preset files stay ignored. Submission, publication and remote operations are pending the developer’s explicit action.

[Step-by-step release checklist](V1_RELEASE_CHECKLIST.md) · [Sandbox and restoration procedures](APP_STORE_CONNECT_IAP.md)
