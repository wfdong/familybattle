# Manual test plan

Record the platform, device model, OS version, Godot version and build. Mark each check PASS, FAIL or NOT TESTED.

## macOS

1. Import `family-battle/project.godot` in Godot and press **F5**. Verify the title, tagline, Settings and six cards. Select each Coming Soon card and confirm it stays on the menu.
2. Resize the window from a tall phone shape to a wider tablet shape. Verify that the menu switches from two columns to three and no label or button is clipped.
3. Select **Tap Battle → Local Two-Player → Start**. Before the countdown ends, click both zones and confirm both scores read zero. Confirm the top zone faces the player across the device and the center text is upright.
4. During play, press and hold **A**. Confirm Player 1 increments once. Press **L** while still holding A and confirm Player 2 increments once. Release the keys, then click once in each zone. Hold and drag the mouse across the center, then release. Confirm only the initial press scores.
5. Run one round in favor of each player and one with equal scores. Verify the scores and winner or draw. Select **Play Again** and verify a fresh ready screen with zero scores. Tap **Play Again** rapidly after another round and verify that only one fresh round opens. Repeat the menu-to-game flow several times, including leaving from Pause mid-round. Return to **Main Menu** from Results.
6. Use a stopwatch on an uninterrupted round and confirm approximately three seconds of countdown followed by ten seconds of play. Repeat and click **Pause** during the countdown, then switch windows during play. Wait several seconds in each case and verify the timer stays frozen until **Resume**.
7. Disable Sound in Settings and run a round. Re-enable it and listen for the countdown, start and finish cues. Change both settings, quit and reopen, and verify the choices persist. Desktop vibration should produce no feedback.

## iPhone and iPad setup

See the [iPhone and iPad build guide](IOS_BUILD_GUIDE.md) for export, signing, and installation.

At the 3 December 2026 V0.1 checkpoint, the user reported successful installation and testing on a physical iPhone and iPad. The V0.2 results are recorded separately in the acceptance record below.

## Physical-device checks

Run these checks on both an iPhone and an iPad. Use an iPhone with a display cutout to verify the upper inset. Simulators and desktop inputs can check layout or navigation but cannot certify physical multitouch or haptics.

1. Launch in portrait and check every screen. Verify settings and navigation remain outside the cutout and home indicator. Check that both tapping zones and scores are visible and that the upper label is readable from the opposite side.
2. Start a round and have two people tap opposite zones at the same instant. Both counters should increase. Hold one finger in each zone and verify that neither score repeats.
3. Hold one finger in one zone and tap another finger in the same zone. It should add no point. Lift the first finger while leaving the second finger down. It should still add no point. Lift and re-tap to score again.
4. Drag a scoring finger across the center, into the other player's zone, and release. Verify the drag scores nothing and a new tap on the original side can score. Test a press held from countdown and verify it produces no delayed points.
5. During countdown and during play, use the app switcher and wait at least five seconds. Return and confirm the game is paused, the timer is frozen and Resume is required. Switch out once while a finger is down. After Resume, verify a fresh tap scores on each side and a held or dragged touch adds no extra point.
6. Play in Airplane Mode. Verify that menu, settings, results and replay work. On a device with vibration enabled at OS and app level, check for a single short vibration at round end. Turn Vibration off and confirm it stays silent. Verify Sound separately and check both settings after a cold launch.

## V0.2 acceptance record

| Validation | Result |
| --- | --- |
| Version | 0.2.0 |
| Physical devices | iPhone and iPad, user-reported |
| Manual acceptance checklist | **PASS**, 31 of 31 checks confirmed by the user |
| Automated regression suite | **PASS**, 211 of 211 checks on Godot 4.7.2 |
| Headless import and 120-frame startup | **PASS** |
| Release readiness | **PASS** |

The 31-check result is the user's aggregate report across the two device platforms. The procedures below can be reused for later builds.

## V0.2 checks on iPhone and iPad

Use the build guide to export 0.2.0. Run this section and the Tap Battle checks above on both devices in portrait. Include a narrow iPhone and a display cutout where hardware is available. Record results per device and build.

### Reaction Battle

1. From the main menu select **Reaction Battle → Local Two-Player → Start**. Confirm the sky-blue upper labels face Player 2, the coral lower labels face Player 1, and both scores, controls, and the shared red/yellow/green cues fit in the safe area.
2. Watch for red WAIT, yellow READY, then green TAP. Tap one side after green. Check that it earns one point and shows its measured time. A player who stays still should have no time displayed. Use **Next Round** and repeat with the other player.
3. Tap during red, then test during yellow on another round. Check that the other player receives one point. Try near-simultaneous presses during both a false-start phase and green. Confirm that any draw adds zero points. Use automated tests for the exact 10 ms boundary.
4. Hold a finger from before the round and drag across the center. Confirm movement alone never scores. On a separate round, let green run for five seconds without touching. Confirm the timeout adds zero points and **Replay Round** works.
5. Switch apps during red, yellow, green, and as soon as possible after a first tap. Return and confirm completed points are preserved and **Restart Round** starts a new sequence. Automated checks inject the brief resolution state.
6. Reach three points and check **Play Again** resets the match. Return to the main menu and verify the other available games and Coming Soon cards.

### Tic Tac Toe

1. Select **Tic Tac Toe → Local Two-Player**. Verify the board stays square on both devices, Player 1 starts with red X, and Player 2 sees the upper label from the opposite side.
2. Tap and release one empty cell. Check that the occupied cell and a held touch add no extra mark. Quickly drag out of an empty cell, return to it without lifting, and release. Verify the board and turn stay the same. Press two cells together and lift both fingers. Check that neither move is accepted. Then make a fresh move.
3. Arrange a win. Verify the result shows all nine cells with the winning three highlighted and a short line animation. Select **Play Again** and verify the empty board, O starting, and retained win count. Play to a draw and verify the draws counter. Use **Reset Match** to return to zero wins and draws with X starting.
4. With a game in progress and a finger down, use the app switcher. Return and verify the marks and turn are preserved. Select **Resume**. Verify the old release does not create a mark and a fresh gesture works.
5. On both devices enable Airplane Mode and play one round of each game. Verify settings, results, replay, sound and supported haptics. Reopen the app and check that feedback settings persist.

## V0.3 acceptance record

| Validation | Result |
| --- | --- |
| Version | 0.3.0 |
| Physical devices | iPhone and iPad, user-reported |
| Manual acceptance checklist | **PASS**, 42 of 42 checks confirmed by the user |
| Automated regression suite | **PASS**, 320 of 320 checks on Godot 4.7.2 |
| Physics stress | **PASS**, 1,456 scenarios with zero validation failures |
| Headless import and 120-frame startup | **PASS** |
| Release readiness | **PASS** |

The 42-check result is the user's aggregate report across both device platforms. The independent review also passed graphical macOS validation and repeated navigation and replay for all four games. The procedures below can be reused for future builds.

## V0.3 Air Hockey checks on iPhone and iPad

Export the 0.3.0 project using the [iPhone and iPad build guide](IOS_BUILD_GUIDE.md). Install through Xcode on a narrow or standard iPhone and on an iPad. Record device model, OS version and result for each item.

1. On both devices open **Air Hockey → Local Two-Player**. Check portrait orientation, safe areas, round paddles and puck, visible goals, and upright controls. From opposite sides, confirm each player can read their own score. Select **Start** and verify that both paddles and puck start symmetrically and that the puck moves after the three-second countdown.
2. Tap near the edge of each paddle and confirm it highlights without jumping. Drag both at once. Cross the centre with one finger, then place a second finger in that half. Verify the original paddle stays in its half, the extra finger cannot acquire it, and lifting the original finger stops movement. Lift and press again to take control.
3. Hit the puck at a side rail, into a corner, and near each post at speed. Verify solid surfaces rebound the puck and a post touch alone adds no point. Score through each opening and verify that only the opposing player gets one point after the puck clears the line. Check that the entire puck fits inside the drawn goal after scoring, then verify the reset, two-second countdown, and alternating serves.
4. Press **Pause** during play and compare the puck and paddles before and after waiting. Select **Resume** and check that the puck moves from the same place and direction after the countdown. Repeat by switching apps during countdown, live play, and goal feedback. Check that Resume is available once the app is active and focused, that no hidden point was awarded, and that old finger motion stays cleared.
5. Let the puck slow or pin it gently against a wall. Check that a persistent stall produces a neutral reset, with no change in points. Reach five points, verify the shared results, then choose **Play Again** and check that scores and positions reset. Exit to the menu and repeat with the other three games.
6. Enable Airplane Mode and repeat a short match. Toggle Sound and Vibration separately in Settings, and check collision and goal audio and supported goal haptics. On iPad, verify that the rink stays centred and the puck and paddles remain circular in portrait.

The desktop checks use mouse and keyboard, and the headless checks use synthetic touch events. They leave physical multi-touch, actual device insets, and device audio/haptics for this checklist.

## Desktop layout captures

The screenshots show Godot running the game on macOS with desktop test inputs. The narrow phone, standard phone, and iPad-shaped windows use simulated safe-area margins. These captures show visual layout and do not certify mobile behavior.

- [Phone main menu](screenshots/v0.2/01-main-menu-phone.png)
- [Reaction Battle red WAIT](screenshots/v0.2/02-reaction-wait-phone.png), [green TAP](screenshots/v0.2/03-reaction-go-phone.png), [round result](screenshots/v0.2/04-reaction-round-result-phone.png), [match result](screenshots/v0.2/05-reaction-match-result-phone.png), [narrow phone layout](screenshots/v0.2/11-reaction-narrow-phone.png), and [iPad-shaped layout](screenshots/v0.2/12-reaction-ipad.png)
- [Tic Tac Toe active board](screenshots/v0.2/06-tic-tac-toe-phone.png) and [winning result](screenshots/v0.2/07-tic-tac-toe-win-phone.png)
- [Narrow phone board](screenshots/v0.2/08-tic-tac-toe-narrow-phone.png), [iPad-shaped board](screenshots/v0.2/09-tic-tac-toe-ipad.png), and [iPad-shaped main menu](screenshots/v0.2/10-main-menu-ipad.png)

## Air Hockey desktop layout captures

Captured from the running macOS build using mouse and keyboard input. The layout probe used simulated device insets and seeded goal shots to exercise the complete scoring and replay flow.

- [Main menu](screenshots/v0.3/01-main-menu.png), [ready screen](screenshots/v0.3/02-ready.png), and [active gameplay](screenshots/v0.3/03-active-game.png)
- [Goal feedback](screenshots/v0.3/04-goal.png), [pause screen](screenshots/v0.3/05-pause.png), [next serve](screenshots/v0.3/06-next-serve.png), and [match result](screenshots/v0.3/10-match-result.png)
- [Narrow iPhone layout](screenshots/v0.3/07-narrow-iphone.png), [iPad layout](screenshots/v0.3/08-ipad.png), and [taller tablet layout](screenshots/v0.3/09-tall-tablet.png)
