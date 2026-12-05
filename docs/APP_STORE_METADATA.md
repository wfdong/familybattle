# Family Battle 1.0.0 · App Store Connect metadata

## English listing

| Field | Proposed value |
| --- | --- |
| App name | Family Battle: 2 Player Games |
| Subtitle | Offline Mini Games for All |
| Primary category | Games |
| Games subcategories | Family and Casual |
| Kids Category | Leave unselected |
| Copyright | 2026 BITCRAFT LABS |
| Bundle ID | `com.roger.familybattle` |
| Support URL | [SUPPORT_HTTPS_URL] |
| Privacy Policy URL | [PRIVACY_POLICY_HTTPS_URL] |
| Marketing URL | Leave blank until the developer provides a URL |
| Version | 1.0.0 |
| What's New | If updating an existing live version, describe only changes relative to that live version. Confirm listing history before using this field. |

Apple allows up to 30 characters each for the name and subtitle, 170 for promotional text, 4,000 for the description, and 100 UTF-8 bytes for keywords. Confirm name availability and the seller and copyright fields in App Store Connect. [App information](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information) · [Platform metadata](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)

### Promotional text

Play four free offline games on one iPhone or iPad. Go solo, share the screen, or try Family Mode. One optional purchase unlocks two more games and bigger cups.

### Description

Share one screen and see who comes out on top. Family Battle brings quick offline matches to iPhone and iPad. Play against the Computer, challenge someone beside you, or use Family Mode to give one player a helping hand.

Four games are free to play:
- Tap Battle
- Air Hockey
- Tic Tac Toe
- Fishing Battle

Play a free Quick Cup with three different games chosen from the four free titles. You can save your cup progress on the device and return later.

One optional purchase unlocks Reaction Battle and Sumo Battle, adds Family Cup and Grand Cup, and expands the Quick Cup game pool to all six games. Games you can access support solo play, local two-player play and Family Mode.

Gameplay works offline. No ads, subscriptions or Family Battle account.

### Keywords

`local,multiplayer,tournament,hockey,fishing,tictactoe,sumo,reaction,arcade,quick,couch`

## In-app purchase

| Field | Value |
| --- | --- |
| Reference name | Family Battle Full Game Unlock |
| Display name | Unlock Full Game |
| Type | Non-consumable |
| Product ID | `com.roger.familybattle.fullgame` |
| English IAP description | Two more games and bigger tournaments. |
| Australian target price | AUD 2.99, subject to the selected App Store Connect price point |
| In-app price | Localized StoreKit `Product.displayPrice` |
| Review screenshot | [Unlock Full Game](../marketing/app_store/v1.0/iap_review/unlock-full-game-xcode-local.png), Xcode-local capture of the actual panel |
| Review notes | [Reviewer instructions](APP_REVIEW_NOTES.md) |

Confirm the price point, storefront availability, product status and Family Sharing decision in App Store Connect. Check the Paid Apps Agreement and banking and tax readiness. If this is the first IAP, submit it with the app version. [Apple IAP information](https://developer.apple.com/help/app-store-connect/reference/in-app-purchases-and-subscriptions/in-app-purchase-information/) · [Submit an IAP](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/)

## Accessibility

Verified in automated scene coverage are accessible control names and status labels, a Reduced Motion setting, and text alongside visual cues in selected screens. These are app features that can be described individually. Leave formal iPhone and iPad Accessibility Nutrition Label claims unset until device testing covers Apple’s common tasks for the specific feature. The current evidence does not establish full VoiceOver, Voice Control, Larger Text, Sufficient Contrast, Differentiate Without Color Alone or Reduced Motion label eligibility. [Apple accessibility label guidance](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels/)

## Review and export compliance

Use the [App Review Notes](APP_REVIEW_NOTES.md), [age-rating answers](AGE_RATING_GUIDE.md) and [privacy questionnaire proposal](PRIVACY_AUDIT.md#proposed-app-privacy-answers). The existing Release plist sets `ITSAppUsesNonExemptEncryption` to false. Confirm the classification for Apple StoreKit, Godot’s Mbed TLS random byte generator and other compiled cryptographic code, plus any destination-specific documentation and reporting obligations. [Apple encryption guidance](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)
