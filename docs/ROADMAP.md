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
- V0.6 physical regressions include the individually unconfirmed Fishing Battle CPU cutoff check. [V0.6 physical regression checklist](MANUAL_TEST_PLAN.md#v06-physical-regression-checklist)

## Future milestones

- Add one local two-player mini-game at a time using the shared registry, session, rules and results.
- Add transparent, configurable handicaps in Family Mode.
- Add local tournaments once the game lineup and common result format support them.
