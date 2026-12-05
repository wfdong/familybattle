# Family Battle monetisation

Family Battle 0.9.0 uses StoreKit 2 for transactions and entitlement verification on iOS.

| Content | Free Edition | Full Game |
| --- | --- | --- |
| Tap Battle, Air Hockey, Tic Tac Toe and Fishing Battle | Unlimited | Unlimited |
| Reaction Battle and Sumo Battle | Visible and locked | Unlimited |
| Quick Cup | Three distinct games drawn from the four free titles | Three distinct games drawn from all six titles |
| Family Cup | Locked | Five distinct games drawn from all six titles |
| Grand Cup | Locked | All six titles exactly once |

Every available game and cup supports 1 Player with Easy, Normal and Hard, same-device 2 Players and Family Mode with either player and each of the three assistance levels. Quick Cup previews, reshuffles and progress recovery are included in Free Edition. Gameplay and persistence are local. There are no ads, gameplay limits, subscriptions, consumables, accounts or backend services.

## Product and price

- Product ID `com.roger.familybattle.fullgame`, using the existing iOS bundle identifier `com.roger.familybattle`.
- Display name **Unlock Full Game**. Product type **Non-consumable**. Ownership is permanent subject to verified store entitlement and revocation rules.
- AUD 2.99 is the Australian target for App Store Connect. The paywall displays the current localized price supplied by the active provider. The mock supplies A$2.99 and identifies itself on screen.

## Access and saves

Only a provider's verified Full Game entitlement grants premium access. Unknown entitlement permits the same gameplay as Free Edition until ownership is verified. An inconclusive refresh, missing price or offline failure keeps already verified ownership in the current process. The iOS provider uses StoreKit's signed current entitlement history across launches. The app stores no purchase flag. The user confirmed a fully offline cold launch retained Full Game after an Apple Sandbox purchase on a physical device. Apple Account isolation and reconciliation remain unconfirmed on physical hardware. [Acceptance record](MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint)

A cup's sequence, results and committed attempts stay intact through upgrade or revocation. New cups use the current eligible pool. Existing cups resume only if the current entitlement covers their cup type and every game in the saved sequence. This includes older six-game-pool Quick Cups that contain a premium title. The protected save screen explains what is required and offers Restore Purchases or explicit abandonment. A live standalone or tournament match can finish normally following verified revocation. Replay and the next cup game use the updated entitlement. Completed cup history remains readable. Replay requires the same access as starting its saved sequence.

## Grown-up gate and purchase states

Locked game and cup selections, the Home unlock entry and the Settings purchase actions open the grown-up prompt on request. There is no prompt on startup or during ordinary free play. The gate generates a new addition question for each entry. It provides a labelled number field, keyboard focus order and Cancel. Three unsuccessful attempts trigger a five-second retry delay that survives dismissal. Answers are discarded on submission. A correct answer authorizes that panel instance for up to five minutes. Dismissal, focus loss and application backgrounding clear the gate. Purchase and restore each require a separate explicit action. The gate is a user-interface step. Apple’s native confirmation handles payment authorization on iOS. Kids Category compliance requires separate review.

The paywall distinguishes loading, availability, an active operation, pending approval, cancellation, failure, restoration and verified ownership. One operation can run at a time. A pending purchase does not confer access and cannot be resubmitted while pending.

## Development and Release

Run from the repository root after Godot import to opt into the mock:

```sh
godot --path family-battle -- --mock-store
```

The mock belongs to the automated test resources. The iOS preset excludes `tests/*`, `scripts/*` and `export_assets/*` from the shipping pack. Both mock injection and command-line loading require a debug runtime, and the mock switch is disabled on iOS. Debug iOS builds can opt into Apple’s Xcode-local StoreKit environment. Release rejects Xcode-local transactions. Without an active provider the paywall shows purchase unavailable and Free Edition remains playable.

## StoreKit and physical testing

[Native integration, export and local testing](STOREKIT_INTEGRATION.md) · [App Store Connect and physical iPhone and iPad acceptance](APP_STORE_CONNECT_IAP.md)
