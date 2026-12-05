# Family Battle V1.0 App Store marketing

This campaign uses the actual Godot V1.0 scenes. Artwork and gameplay come from the original app. Marketing typography uses Noto Sans, and the surrounding graphics are editable.

## Files and upload order

Use the order below under **App Previews and Screenshots**. The full sets are [medium Dynamic Island iPhone](iphone/) at 1206 × 2622 and [13-inch iPad](ipad/) at 2064 × 2752. The [alternate iPhone opener](iphone_medium/) is also 1206 × 2622 and can replace slot 01 in the same group. The final review removed the opaque alpha channel from the eight revised iPhone files and verified that their decoded pixels were unchanged. Apple lists both upload sizes. [Apple screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)

| Order | File suffix | Campaign message |
| --- | --- | --- |
| 01 | play-together | Play Together. Anywhere. |
| 02 | challenge-your-friends | Challenge Your Friends |
| 03 | catch-the-biggest-fish | Catch the Biggest Fish |
| 04 | every-skill-level | Fun for Every Skill Level |
| 05 | become-the-champion | Become the Champion |
| 06 | play-the-computer | Play Against the Computer |
| 07 | four-free-games | 4 Free Games. No Ads. |
| 08 | unlock-all-the-fun | Unlock All the Fun |

- [iPhone contact sheet](contact-iphone.png) · [iPad contact sheet](contact-ipad.png)
- [Image inventory with actual dimensions and byte sizes](image-manifest.csv)
- [Raw viewport captures](raw_captures/) include free and unlocked Home, the rink, bite and catch, Family Mode setup and play, Computer difficulty and play, free Quick Cup setup and preview, standings, championship and the purchase screen.

The campaign distinguishes four free titles from Full Game. Quick Cup is free. Family Cup and Grand Cup require Full Game. No storefront price appears in the promotional PNGs.

## Capture provenance and review image

| Capture folder | Environment |
| --- | --- |
| `raw_captures/iphone/` | iPhone 16 Pro Max, iOS 18.4 Simulator, 1320 × 2868. Xcode-local StoreKit verified Full Game ownership for the unlocked screens. |
| `raw_captures/ipad/` | iPad Pro 13-inch (M4), iPadOS 18.4 Simulator, 2064 × 2752. Xcode-local StoreKit verified Full Game ownership for the unlocked screens. |
| `raw_captures/iphone_medium/` | iPhone 16 Pro, iOS 18.4 Simulator, 1206 × 2622. Free Edition Home is the source for the supplemental image. |

Image composition preserves each viewport's aspect ratio and crops selected panels or cards. A capture-only autoload drives the production scenes and rules. The tournament fixture commits valid results through the production tournament manager. The working Godot project and distribution resources contain none of the capture code or artwork layouts.

The final review passed 1,215 checks with zero failures each in headless and native Godot. A fresh iOS resource pack contained none of the campaign images, campaign fonts or capture tooling. [Final release report](../../../docs/V1_RELEASE_REPORT.md)

The [purchase review screenshot](iap_review/unlock-full-game-xcode-local.png) was captured at 1320 × 2868 from the iPhone 16 Pro Max simulator. The native bridge loaded `com.roger.familybattle.fullgame` using **Xcode-local StoreKit**. The displayed price comes from that local environment. The review PNG drops the fully opaque alpha channel to meet Apple's format rules. Decoded pixel values are identical to the [unmodified viewport capture](raw_captures/iphone/iap-review.png). Capture the loaded offer in a development-signed physical-device build if the review image needs to show Apple Sandbox storefront data. Keep the purchase image separate under **Monetization → In-App Purchases → Full Game → App Review Information**. [Apple IAP screenshot guidance](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/)

No optional App Preview is supplied. A future iPhone preview should use continuous captures of the current gameplay, 886 × 1920 portrait, 15–30 seconds, H.264, up to 30 fps, and at most 500 MB. Apple specifies 1200 × 1600 for the iPad portrait preview. [Apple App Preview specification](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/)

## Editable source and rights

- [Campaign copy, palette and media mapping](source/campaign.json)
- [sRGB composition renderer](source/compose.swift), [iOS capture script](source/capture_gallery.gd), [local StoreKit test](source/CaptureStoreKitTests.swift), and [format validator](source/validate.py)
- Captured game art and original mascots come from BITCRAFT LABS' Family Battle assets. [Project asset inventory](../../../docs/ASSET_INVENTORY.md)
- Noto Sans Regular, SemiBold and ExtraBold are distributed in [source/fonts](source/fonts/) under the [SIL Open Font License](source/fonts/OFL.txt). [Noto font source](https://github.com/notofonts/noto-fonts/tree/main/hinted/ttf/NotoSans)

To refresh the contact sheets and validate the current upload files on macOS, run from the repository root. The validator uses FFmpeg to check that the purchase-review pixels match the original.

```sh
swift marketing/app_store/v1.0/source/compose.swift "$PWD/marketing/app_store/v1.0" --contact-only
python3 marketing/app_store/v1.0/source/validate.py marketing/app_store/v1.0
```

To reproduce the original compositions, including the 1320 × 2868 large iPhone set, run the composer without `--contact-only` against a scratch copy of this asset directory and pass the repository root as the second argument. The scratch location keeps the revised 1206 × 2622 iPhone upload files available.

To regenerate the review PNG from the original opaque viewport capture, run the following from this asset directory.

```sh
ffmpeg -i raw_captures/iphone/iap-review.png -frames:v 1 -pix_fmt rgb24 -update 1 \
  iap_review/unlock-full-game-xcode-local.png
```

For an iOS recapture, add `capture_gallery.gd` as the last autoload to a disposable Godot copy and export that copy as Debug via the repository's iOS export wrapper. Place [prepare_capture_target.rb](source/prepare_capture_target.rb) beside `FamilyBattle.xcodeproj` and run it with Ruby and the `xcodeproj` gem. In the same folder create `LocalStoreKitTests/` containing the Swift test as `LocalStoreKitTests.swift` and the project's existing `FamilyBattle.storekit`. Run the shared `FamilyBattleLocalStoreKit` test scheme on an iOS 18.4 simulator compatible with the Godot simulator binary. Copy PNGs and card coordinates from `user://family-marketing-captures`. Local StoreKit pricing comes from the test fixture. Leave the capture autoload and XCTest configuration out of the shipping project.
