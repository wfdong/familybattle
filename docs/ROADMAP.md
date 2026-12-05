# Roadmap

## V0.1 release validation

- User-reported physical iPhone and iPad installation and testing are recorded in the [iOS build guide](IOS_BUILD_GUIDE.md).
- Record individual device outcomes for multitouch, safe areas, pause and resume, offline play and feedback as they become available.
- Validate App Store distribution or Android packaging when targeting those releases.

## V0.2 stable checkpoint

- Reaction Battle and Tic Tac Toe join Tap Battle in release 0.2.0.
- Release readiness **PASS**. The user reported 31 of 31 manual acceptance checks passed on physical iPhone and iPad. All 211 automated checks passed. [Manual acceptance record](MANUAL_TEST_PLAN.md#v02-acceptance-record)
- V0.2 is ready to serve as the baseline for V0.3.

## V0.3 stable checkpoint

- Air Hockey joins the offline local two-player lineup in release 0.3.0.
- Release readiness **PASS**. All 320 automated checks passed, and all 1,456 physics stress scenarios completed with zero validation failures. The user confirmed 42 of 42 manual acceptance checks on physical iPhone and iPad. [Manual acceptance record](MANUAL_TEST_PLAN.md#v03-acceptance-record)
- V0.3 is ready to serve as the baseline for V0.4.

## V0.4 stable checkpoint

- Sumo Battle and Fishing Battle bring the offline local two-player lineup to six games.
- Release readiness **PASS**. The user reported 55 of 55 manual acceptance items passed across physical iPhone and iPad testing. The checkpoint passed all 461 automated checks and both physics stress suites. [V0.4 acceptance record](MANUAL_TEST_PLAN.md#v04-acceptance-record)
- V0.4 is ready to serve as the baseline for V0.5.

## V0.5 stable checkpoint

- All six games support local CPU opponents with Easy, Normal and Hard choices.
- V0.5 is accepted for continued development after 580 automated checks passed and the user reported successful overall iPhone and iPad validation. [V0.5 acceptance record](MANUAL_TEST_PLAN.md#v05-release-acceptance-record)
- The Fishing Battle computer cutoff check carried forward from V0.5 and passed physical testing in V0.6. [V0.6 acceptance record](MANUAL_TEST_PLAN.md#v06-release-acceptance-record)

## V0.6 stable checkpoint

- Added optional, transparent help for either player across the six Family Mode games and updated single-player Computer wording.
- Release readiness **PASS**. The user reported all manual acceptance checks passed on physical iPhone and iPad. The checkpoint passed all 785 automated checks. [V0.6 acceptance record](MANUAL_TEST_PLAN.md#v06-release-acceptance-record)
- V0.6 is ready to serve as the baseline for V0.7.

## V0.7 stable checkpoint

- Quick, Family, and Grand Cups reuse all six games with existing standalone modes, local recovery, and replay.
- Release readiness **PASS**. All 1,024 automated checks passed, and the user reported passing all 58 manual acceptance items on physical iPhone and iPad. [V0.7 acceptance record](MANUAL_TEST_PLAN.md#v07-release-acceptance-record)
- V0.7 is ready to serve as the baseline for V0.8.

## V0.8A internal milestone

- Refreshes the design system, branding and navigation. V0.7 remained the stable release during this milestone.
- V0.8B extends the design system into gameplay. [Design system](DESIGN_SYSTEM.md)

## V0.8B internal milestone

- Updated gameplay presentation, audio, and celebrations across all six games. Physical-device verification of the refreshed feedback was pending during this milestone. [V0.8B validation](MANUAL_TEST_PLAN.md#v08b-gameplay-presentation)

## V0.8 stable checkpoint

- Version 0.8.0 completes the performance, resource and app icon polish pass. Debug and Release packs and unsigned iOS builds passed validation.
- Release readiness **PASS**. The user reported successful physical iPhone and iPad acceptance, and the checkpoint passed all 1,102 automated checks. [V0.8 acceptance record](MANUAL_TEST_PLAN.md#v08-stable-release-acceptance)
- V0.8 is ready to serve as the baseline for V0.9. [Performance report](PERFORMANCE_REPORT.md)

## V0.9A internal milestone

- Introduces the four-game Free Edition, free Quick Cups, Full Game access policy, grown-up gate, purchase UI and development-only provider. V0.8.0 remains the stable release. [Monetisation](MONETISATION.md) · [Validation](MANUAL_TEST_PLAN.md#v09a-monetisation-validation)

## V0.9B

- Integrated the native Apple provider and repeatable iOS export with version 0.9.0. [Integration](STOREKIT_INTEGRATION.md)

## V0.9C independent review

- Hardened the verification and finishing path, separated Release from Xcode-local transactions, and added guardrails for modal expiry, pending approval and stale tournament actions.
- The independent review recorded **CONDITIONAL PASS** while the physical purchase and offline-access checks were pending.

## V0.9 stable checkpoint

- Release readiness **PASS**. The user confirmed a physical-device Apple Sandbox purchase and all 12 offline entitlement checks, including a fully offline cold launch. [Acceptance record](MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint)
- V0.9 is ready to serve as the baseline for V1.0 App Store release preparation. Device-specific coverage, outstanding Sandbox scenarios, distribution verification, and App Review remain part of that preparation. [Device procedures](APP_STORE_CONNECT_IAP.md)

## V1.0 release candidate

- Preserve V0.9 features, commercial access, and save compatibility while preparing the App Store build.
- App Store screenshots and draft listing materials are prepared. The final review returned **CONDITIONAL PASS**. Confirm the owning Team and build number, publish the authorized public pages, validate the signed archive, and complete V1.0 device and TestFlight acceptance before distribution. [Final release report](V1_RELEASE_REPORT.md)

## Future milestones

- Review how Air Hockey feels when both players converge on the puck. Retain the targeted pursuit benchmark as a stress comparison for that review. [Benchmark methodology](MANUAL_TEST_PLAN.md#v06-automated-and-desktop-validation)
- Add one local two-player mini-game at a time using the shared registry, session, rules and results.
