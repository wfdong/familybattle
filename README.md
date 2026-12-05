# Family Battle

Family Battle is an offline collection of same-device mini-games from BITCRAFT LABS. It has six mini-games and local tournaments in 1 Player, 2 Players, and Family Mode. The current candidate is 1.0.0. V0.9.0 is the latest stable checkpoint and introduced Free Edition and Full Game on iOS.

| Content | Free Edition | Full Game |
| --- | --- | --- |
| Tap Battle, Air Hockey, Tic Tac Toe and Fishing Battle | Unlimited, all modes | Unlimited, all modes |
| Reaction Battle and Sumo Battle | Visible with a Full Game lock | Unlimited, all modes |
| Quick Cup | Three distinct games from the four free titles | Three distinct games from all six titles |
| Family Cup and Grand Cup | Require Full Game | Five or six distinct games from all six titles |

All available games and cups include Easy, Normal and Hard for 1 Player, same-device 2 Players, and all Family assistance choices. iOS uses Apple StoreKit 2 for the one-time Full Game purchase. Other platforms start in Free Edition. A labelled desktop development mock exercises the purchase flows without payments. [Monetisation and offline access](docs/MONETISATION.md)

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

Choose a game, then **1 Player**, **2 Players**, or **Family Mode**. Choose **Easy**, **Normal**, or **Hard** when playing against the computer. You play on the bottom or as X, and the Computer label faces you. Play Again keeps the mode and difficulty. Solo Results also offers **Change Mode or Difficulty**.

In **Family Mode**, choose which player receives assistance, choose **A Little Help**, **More Help**, or **Super Help**, and read the game-specific preview before pressing **Start**. A star marks the assisted player during the match. **Play Again** keeps the selection and **Change Assistance** returns to setup.

Choose **Tournament** on the home screen to play a Quick Cup (3 games). Full Game also unlocks Family Cup (5 games) and Grand Cup (6 games). Pick a mode, review the game order, and reshuffle before starting if you like. A match win earns 3 cup points and a draw earns 1 each. Use **View Standings** after a match and **Next Game** when you are ready.

**Save and Exit** keeps completed results on the device. Reopen **Resume Tournament** after interruption. A match interrupted by closing the app or saving and exiting restarts from its opening state. Normal backgrounding uses the existing in-game pause. **Play Again** on the championship screen starts a fresh cup with the same settings and sequence. [Tournament acceptance checklist](docs/MANUAL_TEST_PLAN.md#v07-iphone-and-ipad-acceptance)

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

V1.0 readiness is **CONDITIONAL PASS**. The local 1.0.0 build 1 archive, App Store campaign, offline privacy policy and metadata draft are ready for review. Both Godot runs passed 1,215 checks. Confirm the authoritative signing Team, build number and public URLs, then complete signed Apple validation and V1.0 physical-device and TestFlight acceptance. [Final release report](docs/V1_RELEASE_REPORT.md) · [Release checklist](docs/V1_RELEASE_CHECKLIST.md)

V0.9 release readiness is **PASS**. The user reported a verified Apple Sandbox purchase on a physical device, a fully offline cold launch with Full Game still available, and all 12 offline entitlement checks passing. The physical device type was not specified. [V0.9 checkpoint](docs/MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint) · [Native integration and export](docs/STOREKIT_INTEGRATION.md) · [App Store Connect setup](docs/APP_STORE_CONNECT_IAP.md)

V0.8.0 release readiness is **PASS**. The user reported successful physical iPhone and iPad acceptance. The release checkpoint passed all 1,102 automated checks. [V0.8 acceptance record](docs/MANUAL_TEST_PLAN.md#v08-stable-release-acceptance) · [Performance and build report](docs/PERFORMANCE_REPORT.md)

V0.8B is an internal gameplay presentation milestone. It refreshes all six games and adds bounded visual and audio feedback. [Gameplay gallery](docs/screenshots/v0.8b/) · [Validation](docs/MANUAL_TEST_PLAN.md#v08b-gameplay-presentation)

V0.8A is an internal presentation milestone. It adds mascot branding, illustrated navigation, a shared theme, and local Reduced Motion. V0.7 was the stable release during this milestone. [Design system](docs/DESIGN_SYSTEM.md) · [Before and after gallery](docs/screenshots/v0.8a/)

V0.7 release readiness is **PASS**. The user reported passing all 58 manual acceptance items on physical iPhone and iPad. The release checkpoint passed all 1,024 automated checks. [V0.7 acceptance record](docs/MANUAL_TEST_PLAN.md#v07-release-acceptance-record)

V0.6 release readiness is **PASS**. The user reported that all manual acceptance checks passed on physical iPhone and iPad, including the Fishing Battle computer cutoff at 45 seconds. The release checkpoint passed all 785 automated checks. [V0.6 acceptance record](docs/MANUAL_TEST_PLAN.md#v06-release-acceptance-record) · [Godot macOS screenshots](docs/screenshots/v0.6/)

V0.5 was **accepted for continued development** after overall physical iPhone and iPad validation and 580 passing automated checks. The individual Fishing Battle computer cutoff was still open at that checkpoint and was confirmed on physical devices in V0.6. [V0.5 acceptance record](docs/MANUAL_TEST_PLAN.md#v05-release-acceptance-record) · [Godot macOS screenshots](docs/screenshots/v0.5/)

V0.4 release readiness is **PASS**. The user reported that all 55 items on the user-facing manual checklist passed on physical iPhone and iPad. The release checkpoint reran all 461 automated checks and both physics stress suites with zero failures. [V0.4 acceptance record](docs/MANUAL_TEST_PLAN.md#v04-acceptance-record) · [Godot macOS screenshots](docs/screenshots/v0.4/)

Sound, Vibration, Reduced Motion and your last selected Computer difficulty are saved locally in `user://settings.json`. Vibration depends on the device and OS settings. Desktop vibration is a no-op.

If interrupted, Tap Battle freezes its timer. Reaction Battle discards the current round and offers **Restart Round**. Tic Tac Toe keeps the board and turn until **Resume**. Air Hockey freezes the rink and resumes live play after a short countdown, preserving puck position and velocity. Sumo Battle freezes the ring and fighters. Fishing Battle preserves waiting and feedback timers and counts an interrupted bite as a miss on Resume. Returning to the main menu or force-quitting ends the session.

Reaction Battle measures the interval between the app issuing the green cue and the input callback. Display and touch sampling limit timing accuracy. The 10 ms rule applies to app timestamps. The V0.3 release checkpoint passed with 320 automated checks and 1,456 Air Hockey physics stress scenarios. The user confirmed that all 42 manual acceptance checks passed on physical iPhone and iPad. App Store distribution and Android deployment remain unverified. [V0.3 acceptance record](docs/MANUAL_TEST_PLAN.md#v03-acceptance-record)

- [Architecture and mini-game integration](docs/ARCHITECTURE.md)
- [Product requirements](docs/PRODUCT_REQUIREMENTS.md)
- [iPhone and iPad build guide](docs/IOS_BUILD_GUIDE.md)
- [Manual test plan for macOS, iPhone and iPad](docs/MANUAL_TEST_PLAN.md)
- [Roadmap](docs/ROADMAP.md)
- [Changelog](CHANGELOG.md)
