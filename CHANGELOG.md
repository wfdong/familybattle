# Changelog

## 0.9.0

### Stable release checkpoint

- Release readiness **PASS**. The user reported a verified Apple Sandbox purchase on physical hardware, an offline cold launch that retained Full Game, and 12 of 12 offline entitlement checks passed. Device-specific and additional commerce test outcomes remain unconfirmed.
- Preserved all 1,210 Godot checks, including the nine Home order checks added after the independent review. Fresh unsigned arm64 iOS builds and the native StoreKit checks passed. [Checkpoint record](docs/MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint)

### V0.9B and V0.9C

- Integrated Apple's StoreKit 2 for localized price, native purchase confirmation, current entitlements, transaction updates and explicit Restore Purchases.
- Added an automated iOS export that builds and links the native bridge and excludes commerce test resources from the app.
- The independent review added bundle and environment validation, Xcode-local rejection in Release, and guards against stale entitlement snapshots and tournament actions behind the grown-up gate. It also time-limited gate authorization and improved malformed event and pending handling.
- Home displays Tap Battle, Air Hockey, Tic Tac Toe, and Fishing Battle first, followed by Reaction Battle and Sumo Battle. Unlocking Full Game removes the locks in place. [Home order acceptance](docs/MANUAL_TEST_PLAN.md#v09-home-card-order)
- At the independent review, release readiness was **CONDITIONAL PASS** pending physical Apple Sandbox acceptance. [Independent review](docs/MANUAL_TEST_PLAN.md#v09c-independent-release-review)

## V0.9A · internal milestone

- Added unlimited access to four free games in every mode and free Quick Cups drawn from those four titles. Full Game adds Reaction Battle, Sumo Battle, Family Cup, Grand Cup and a six-game Quick Cup pool.
- Added a dismissible grown-up gate, paywall and Settings purchase actions. The production fallback stays in Free Edition until a native provider can verify ownership. The labelled mock runs only in development.
- Kept existing cup sequences and results intact across upgrades, uncertain entitlement and verified revocation. A live match can finish before the next access check.
- Documented the bundle-aligned product ID, Australian pricing target and StoreKit follow-up. [Monetisation](docs/MONETISATION.md) · [Validation](docs/MANUAL_TEST_PLAN.md#v09a-monetisation-validation)

## 0.8.0

### Stable release checkpoint

- Release readiness **PASS**. The user reported successful physical iPhone and iPad acceptance. The checkpoint passed 1,102 checks with zero failures on Godot 4.7.2.
- Headless import, startup, the seven-phase forced-exit probe, and the Debug and Release export pack checks passed. [V0.8 acceptance record](docs/MANUAL_TEST_PLAN.md#v08-stable-release-acceptance)

### Independent review

- Synchronized visible and accessible gameplay action captions after resume and round changes.
- Limited tournament retry errors to one opaque dialog and cancelled deferred celebrations and board motion on interruption. [Independent acceptance checklist](docs/MANUAL_TEST_PLAN.md#v08-independent-device-acceptance)

### Implementation

- Added the original sRGB mascot app icon and cream launch presentation. The local iOS preset uses the 1024-pixel master and device-scale launch artwork.
- Reduced redundant Fishing and Sumo HUD updates while retaining their score, cue and timer boundaries. Excluded test fixtures, tools and native-only art from the shipping pack.
- Verified unsigned Debug and Release iOS outputs and their packaged routes, including all six games. The stable checkpoint records physical-device acceptance above. [Performance report](docs/PERFORMANCE_REPORT.md)

## V0.8B · internal milestone

- Added scene-owned gameplay feedback, original procedural sound, and Reduced Motion support across the six games. Updated gameplay art and tournament celebrations.
- Reaction Battle’s green cue is visual-only and appears through the same callback that sets the green timestamp. Fishing’s bite instruction remains immediate. Tournament result celebrations wait for a successful save.
- Retained the existing rules, match timing, AI tuning, solver geometry, and tournament persistence. [Gameplay presentation review](docs/MANUAL_TEST_PLAN.md#v08b-gameplay-presentation)

## V0.8A · internal milestone

- Added original mascot branding, illustrated game cards, and a shared visual system for home, setup, settings, results, and tournament navigation.
- Added local Reduced Motion and short presentation-only feedback that leaves route handling immediate. [Design system](docs/DESIGN_SYSTEM.md)

## 0.7.0

### Stable release checkpoint

- Release readiness **PASS**. The user reported that all 58 manual acceptance items passed on physical iPhone and iPad.
- Godot 4.7.2 passed all 1,024 automated checks, including 157 tournament orchestration scenarios and integration across all six games. Headless import and 120-frame startup passed. The macOS recovery probe passed all seven phases across six forced process exits. [V0.7 acceptance record](docs/MANUAL_TEST_PLAN.md#v07-release-acceptance-record)

### Changes

- Added offline Quick, Family, and Grand Cups with a sequence preview and pre-start reshuffle. Existing solo, local two-player, and Family Mode settings apply to every match in the cup.
- Added standings, championship results, replay, and local recovery. Completed match results survive relaunch. Interrupted matches restart with the same slot-specific seeds. Cup points use 3 for a win and 1 per player for a draw.
- Independent review tightened scene routing, rejected inconsistent saved attempt identifiers, and refreshed the result screen after a successful background retry.
- Exit confirmation accepts each action once and restores focus on dismissal.
- Added tournament simulation, persistence, and production-scene coverage. [V0.7 manual test plan](docs/MANUAL_TEST_PLAN.md#v07-iphone-and-ipad-acceptance)

## 0.6.0

### Stable release checkpoint

- Release readiness **PASS**. The user confirmed that all manual acceptance checks passed on physical iPhone and iPad, including that the Fishing Battle Computer stops casting, reeling and scoring at the 45-second cutoff.
- All 785 automated checks passed on Godot 4.7.2. The checkpoint reran both standard and Family Mode physics suites, the AI benchmarks, exhaustive Hard Tic Tac Toe and the Family hint oracle. Headless import and 120-frame startup passed.
- The targeted Air Hockey extreme-condition benchmark recorded 350 legal goals and 3,250 neutral recoveries across 3,600 two-paddle pursuit scenarios. These observations are retained for future gameplay review. [V0.6 validation record](docs/MANUAL_TEST_PLAN.md#v06-automated-and-desktop-validation)

### Changes

- Added Family Mode to all six games. Either player can receive A Little Help, More Help, or Super Help. Setup previews the effect, gameplay shows a star, and replay preserves the selection.
- Added transparent tap scoring, effective reaction times, Tic Tac Toe hints, per-end Air Hockey geometry, unequal-mass Sumo physics, and extended Fishing reel windows.
- Uses Computer in solo gameplay and results, with an original robot icon in difficulty selection. The standard 1 Player and 2 Players options remain available.
- Godot 4.7.2 passed 753 automated checks, including the V0.5 baseline, both original physics stress suites, and 1,200 new Family Mode scenarios per solver. Headless import, startup and native macOS validation passed.
- The independent review rejected invalid Family setup prefills before navigation and added a checkmark to the selected player. All 785 checks passed. Additional validation covered 3,600 two-paddle Hockey scenarios, 9,040 Family Tic Tac Toe hint decisions, and exact solo Fishing cast and reel cutoffs.

## 0.5.0

### Stable release checkpoint

- Accepted for continued development after the user reported successful overall validation on physical iPhone and iPad.
- All 580 automated checks passed at the checkpoint, including both physics stress suites, all seeded AI benchmarks and exhaustive Hard Tic Tac Toe verification. Godot 4.7.2 headless import and 120-frame startup passed.
- A separate live-scene probe verified the Fishing CPU cutoff at 45 seconds. The individual physical-device check was carried forward from V0.5 and closed at the V0.6 checkpoint. [V0.5 acceptance record](docs/MANUAL_TEST_PLAN.md#v05-release-acceptance-record)

### Changes

- Added offline single-player Easy, Normal and Hard modes for all six games. Local two-player remains available.
- Added computer controllers that use existing gameplay actions and physics limits, including complete Minimax for Hard Tic Tac Toe.
- Added CPU labels and difficulty selection, solo results, replay at the same difficulty and locally remembered difficulty.
- All 563 automated checks passed, including the V0.4 baseline, both production physics stress suites, and the new AI simulations. Exhaustive Hard Tic Tac Toe traversal returned zero CPU losses for both starting orders. Headless import, 120-frame startup and native macOS validation passed.
- The independent review fixed overdue Tap actions after interruption, Fishing CPU casts after skipped phases and seed draws on Resume, Air Hockey CPU recovery at the top rail, and Sumo CPU steering near the shrinking rim. All 580 checks passed, with 17 added. An independent Tic Tac Toe oracle verified every reachable CPU turn.

## 0.4.0

### Stable release checkpoint

- Release readiness **PASS**. The user reported 55 of 55 manual acceptance items passed across physical iPhone and iPad testing.
- Godot 4.7.2 headless import and 120-frame startup passed. All 461 automated checks passed, including the 320-check V0.3 baseline. The Sumo and Air Hockey production solvers passed 1,560 and 1,456 deterministic scenarios respectively, with zero validation failures. The independent review also passed native macOS graphical validation. [V0.4 acceptance record](docs/MANUAL_TEST_PLAN.md#v04-acceptance-record)

### Changes

- Added Sumo Battle with simultaneous joysticks, a fixed-step equal-mass solver, symmetric centre-based ring-outs and a shrinking arena. First to three round wins takes the match.
- Added Fishing Battle with two independent ponds, five fish, seed-matched opportunities and a 45-second timer. Results show catches, misses and the best fish for each player.
- Both games use the existing offline local mode, settings, theme, navigation and Results. Added desktop controls, lifecycle coverage, production-solver stress coverage and macOS layout captures.
- The independent review fixed Sumo’s dropped frame time and oblique ring-out rounding, and Fishing’s lost mouse ownership, post-cutoff ownership and interruption cues.

## 0.3.0

### Stable release checkpoint

- Release readiness **PASS**. The user confirmed 42 of 42 manual acceptance checks on physical iPhone and iPad.
- All 320 automated checks passed on Godot 4.7.2. Headless import, the 120-frame startup smoke test, and repeated navigation and replay passed.
- All 1,456 deterministic physics stress scenarios completed with zero invalid puck escapes, invalid or duplicate goals, non-finite positions or velocities, puck overspeed violations, invalid poses, or unresolved stalls.

### Changes

- Added offline two-player Air Hockey with first-to-five scoring, mirrored serves, full-puck goal detection, paddle dragging, and desktop keyboard controls.
- Added a fixed-step swept collision solver with neutral stuck-puck recovery, pause and resume, and shared results and replay.
- Added Air Hockey rules, input, physics, and scene tests, plus macOS layout captures.
- Resolved contacts inside the rail tolerance without letting the puck pass through. Goals now require strict pocket clearance, and the drawn pocket fits the fully scored puck.
- Blocked Resume until the app is active and focused. A mouse motion reporting the left button released now drops stale paddle control.
- Expanded deterministic stress coverage to 1,456 scenarios, including 256 goal-post grazing cases with both paddles moving.

## 0.2.0

### Stable release checkpoint

- Release readiness **PASS**. The user reported that all 31 manual acceptance checks passed across physical iPhone and iPad validation.
- All 211 automated checks, including navigation and replay stress checks, passed on Godot 4.7.2. Headless import and the 120-frame startup smoke test passed.

### Changes

- Added local two-player Reaction Battle with traffic-light cues, timestamp-based draws, false starts, timeouts and first-to-three scoring.
- Added local two-player Tic Tac Toe with a square board, an animated winning line, alternating starters and session win/draw counters.
- Added interruption handling tailored to each new game, plus deterministic rules, input, and scene regression coverage.
- Enforced Reaction Battle's 10 ms resolution cutoff even when the next frame is delayed.
- Prevented Godot from hiding out-and-back board drags by merging motion events while Tic Tac Toe is open.

## 0.1.0

### Stable checkpoint · 3 December 2026

- Recorded user-reported installation and testing on physical iPhone and iPad. The iPad installed successfully after freeing device storage. Individual device test results remain unrecorded.
- Documented the iOS build configuration and kept generated exports, caches, and local signing material out of Git.

### Release review fixes

- Count elapsed round time up to a pause or focus-loss notification and freeze the clock until Resume.
- Reject overlapping scene changes and replay without a result. Discard deferred results from an exited game and avoid duplicate safe-area updates on resume.
- Verify settings writes before replacing the saved file so a failed or truncated write preserves the last valid settings.
- Expanded regression coverage for touch reuse and cancellation, scene cleanup, navigation, timing boundaries and settings recovery.

### Initial implementation

- Added Tap Battle for two players on one device with a three-second countdown, ten-second round, pause and resume, results and replay.
- Added a responsive game menu, original geometric artwork and coming-soon entries for Air Hockey, Tic Tac Toe, Reaction Battle, Sumo Battle and Fishing Battle.
- Added independent touch routing, desktop mouse and A/L input, safe-area layout and rotated Player 2 gameplay labels.
- Added on-device feedback settings, generated sound cues and a supported-device vibration cue.
- Added deterministic headless tests and platform-specific manual checks.
