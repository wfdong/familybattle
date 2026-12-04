# Family Battle

Family Battle is an offline collection of same-device mini-games from BITCRAFT LABS. Version 0.5.0 includes six games for solo play against a computer or for two people sharing a device.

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

Choose a game, then **Local Two-Player** or **Single Player**. In Single Player, choose **Easy**, **Normal**, or **Hard**. The human plays on the bottom or as X and the CPU is shown upright at the top. Play Again keeps the mode and difficulty. The Results screen also offers Change Mode or Difficulty.

| Game | How to play |
| --- | --- |
| Tap Battle | After a three-second countdown, tap your side for ten seconds. Player 1 is on the bottom and Player 2 is on the top. High score wins. |
| Reaction Battle | Wait through red and yellow. Tap your side on green. A false start gives the other player a point. Reactions within 10 ms draw, and no response for five seconds times out. Select **Next Round** to continue. First to three points wins. |
| Tic Tac Toe | Player 1 is red X and Player 2 is blue O. Tap and release an empty cell on your turn. Make three in a row to win. **Play Again** keeps session wins and draws and alternates the starter. **Reset Match** clears these counters. |
| Air Hockey | Drag your paddle to send the puck completely across the opposing goal line. First to five goals wins. |
| Sumo Battle | Use your joystick to push your rival’s centre beyond the shrinking ring. First to three round wins takes the match. |
| Fishing Battle | Cast in your pond and tap again when the bite cue appears. Catch fish for points during the 45-second match. |

On desktop, click the zones or use **A** and **L** for Tap Battle and Reaction Battle. These controls use the physical keys on a US layout and ignore auto-repeat. Use the mouse to click board cells in Tic Tac Toe. In Air Hockey, use **WASD** for Player 1, the **arrow keys** for Player 2, or drag either paddle with the mouse. Sumo Battle uses the same keys or mouse-dragged joysticks. Fishing Battle uses **A** and **L** or a fresh click in either pond. In solo play, use the Player 1 controls. Tic Tac Toe accepts a fresh tap or click on your turn.

## Automated checks

From the repository root:

```sh
./family-battle/scripts/run_tests.sh
```

Set `GODOT_BIN` to override engine discovery. The script imports resources, runs deterministic unit and scene-integration checks, and exits nonzero on a failed check, engine error or missing completion summary. For a standalone startup smoke test, run `godot --headless --path family-battle --quit-after 120`.

## Release status

V0.5 is **accepted for continued development**. The user reported that physical iPhone and iPad testing passed overall. All 580 automated checks passed at the checkpoint. The Fishing Battle CPU cutoff passed automated verification and remains individually unconfirmed on physical devices. [V0.5 acceptance record](docs/MANUAL_TEST_PLAN.md#v05-release-acceptance-record) · [Godot macOS screenshots](docs/screenshots/v0.5/)

V0.4 release readiness is **PASS**. The user reported that all 55 items on the user-facing manual checklist passed on physical iPhone and iPad. The release checkpoint reran all 461 automated checks and both physics stress suites with zero failures. [V0.4 acceptance record](docs/MANUAL_TEST_PLAN.md#v04-acceptance-record) · [Godot macOS screenshots](docs/screenshots/v0.4/)

Sound, Vibration and your last selected CPU difficulty are saved locally in `user://settings.json`. Vibration depends on the device and OS settings. Desktop vibration is a no-op.

If interrupted, Tap Battle freezes its timer. Reaction Battle discards the current round and offers **Restart Round**. Tic Tac Toe keeps the board and turn until **Resume**. Air Hockey freezes the rink and resumes live play after a short countdown, preserving puck position and velocity. Sumo Battle freezes the ring and fighters. Fishing Battle preserves waiting and feedback timers and counts an interrupted bite as a miss on Resume. Returning to the main menu or force-quitting ends the session.

Reaction Battle measures the interval between the app issuing the green cue and the input callback. Display and touch sampling limit timing accuracy. The 10 ms rule applies to app timestamps. The V0.3 release checkpoint passed with 320 automated checks and 1,456 Air Hockey physics stress scenarios. The user confirmed that all 42 manual acceptance checks passed on physical iPhone and iPad. App Store distribution and Android deployment remain unverified. [V0.3 acceptance record](docs/MANUAL_TEST_PLAN.md#v03-acceptance-record)

- [Architecture and mini-game integration](docs/ARCHITECTURE.md)
- [Product requirements](docs/PRODUCT_REQUIREMENTS.md)
- [iPhone and iPad build guide](docs/IOS_BUILD_GUIDE.md)
- [Manual test plan for macOS, iPhone and iPad](docs/MANUAL_TEST_PLAN.md)
- [Roadmap](docs/ROADMAP.md)
- [Changelog](CHANGELOG.md)
