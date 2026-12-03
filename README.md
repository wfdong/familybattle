# Family Battle

Family Battle is an offline collection of same-device mini-games from BITCRAFT LABS. Version 0.1.0 has one playable game, Tap Battle. Two players face each other, wait for the three-second countdown, then tap their own zones for ten seconds. The higher score wins and equal scores draw.

## Requirements

- Godot 4.7 stable with the Compatibility renderer. Verified with Godot 4.7.2.
- macOS and Xcode with matching Godot export templates for iPhone and iPad builds.
- Bash for the test runner. The game and its tests use built-in Godot features and original assets.

## Open and run

From the repository root, import [family-battle/project.godot](family-battle/project.godot) in the Godot Project Manager and press **F5**. You can also run it from the terminal:

```sh
cd family-battle
godot --headless --editor --path . --import
godot --path .
```

If Godot is installed as a macOS app and the shell cannot find it, substitute `/Applications/Godot.app/Contents/MacOS/Godot` for `godot`.

Choose **Tap Battle → Local Two-Player → Start**. On a phone or tablet, Player 1 taps the bottom zone and Player 2 taps the top zone. On desktop, click either zone or press **A** for Player 1 and **L** for Player 2. Release between taps. The keyboard controls use those physical keys on a US layout, and key repeat is ignored. A mouse can exercise one pointer; A and L can exercise both players independently.

## Automated checks

From the repository root:

```sh
./family-battle/scripts/run_tests.sh
```

Set `GODOT_BIN` to override engine discovery. The script imports resources, runs deterministic unit and scene-integration checks, and exits nonzero on a failed check, engine error or missing completion summary. For a standalone startup smoke test, run `godot --headless --path family-battle --quit-after 120`.

## V0.1 status

Tap Battle includes scores, pause and explicit resume, results, replay and a return to the main menu. The other five game cards are marked **Coming Soon**. The Sound and Vibration settings are saved on the device in `user://settings.json`. Sound provides generated countdown, start and finish cues. Vibration requests one short pulse at the end of the round on supported mobile hardware. Desktop vibration is a no-op.

The user reported successful V0.1 installation and testing on a physical iPhone and iPad. Individual device test results are still unrecorded, including multitouch, safe areas and haptics. App Store distribution and Android deployment are unverified. A force-quit or OS termination starts a fresh session.

- [Architecture and mini-game integration](docs/ARCHITECTURE.md)
- [V0.1 product requirements](docs/PRODUCT_REQUIREMENTS.md)
- [iPhone and iPad build guide](docs/IOS_BUILD_GUIDE.md)
- [Manual test plan for macOS, iPhone and iPad](docs/MANUAL_TEST_PLAN.md)
- [Roadmap](docs/ROADMAP.md)
- [Changelog](CHANGELOG.md)
