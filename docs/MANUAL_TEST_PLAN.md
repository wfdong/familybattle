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

## V0.4 acceptance record

| Check | Result |
| --- | --- |
| Engine and build | Godot 4.7.2 stable, Family Battle 0.4.0 |
| Regression | 461 passed, 0 failed, including the 320-check V0.3 baseline. The independent review added 17 checks to the 444-check V0.4 implementation suite. |
| Air Hockey stress | 1,456 deterministic scenarios, zero validation failures |
| Sumo stress | 1,560 seeded mirrored scenarios, zero validation failures across 1,200 original scenarios and 360 near-tangent approaches |
| Headless checks | Import and 120-frame main menu startup passed at the release checkpoint |
| macOS graphical checks | Both games launched from the six-game menu, accepted desktop input, reached Results and replayed. Simulated narrow and standard phone, iPad and tall-tablet layouts fit. The review checked both player orientations, symmetric control rectangles, keyboard and mouse actions, and silence when Fishing is interrupted at bite onset. |
| Physical iPhone and iPad | **PASS**, 55 of 55 items on the user-facing manual checklist, as reported by the user |
| Release readiness | **PASS** |

The physical-device result is the user's aggregate report across iPhone and iPad. The procedures below are the repository's reusable test plan. Device models, OS versions and per-device logs were not supplied.

The native Godot captures use viewport sizes of 320 × 568, 390 × 844, 690 × 920 and 680 × 980 with simulated safe-area insets. The graphical run used the real Sumo countdown and physics callbacks, then directed ring-out positions and shrink time for reproducible captures. Fishing used the production scene with an injected clock and seed. [macOS captures](screenshots/v0.4/)

## V0.4 iPhone and iPad acceptance

Export and install version 0.4.0 using Xcode's Debug scheme and the [iPhone and iPad build guide](IOS_BUILD_GUIDE.md#v04-export). Run every item on a physical iPhone and a physical iPad in portrait. Record the model, OS version, build, item result and notes for each. Use two people for simultaneous input. Repeat the layout checks on a narrow iPhone if one is available.

| ID | Procedure and expected result |
| --- | --- |
| 01 | Enable Airplane Mode, force-quit and relaunch. Open Local Two-Player for each of the six games. Play a round or make a valid move, then return to the menu. |
| 02 | Open Sumo Battle. Read both score banners from their respective ends. Confirm Start, instructions, Pause and joysticks fit between the system insets, and both the ring and fighters are circular. |
| 03 | Hold both joysticks before Start countdown ends. Confirm the fighters stay still. Release both fingers, then drag both joysticks. Confirm each moves only its own fighter. |
| 04 | Move one finger a small amount and then farther. Confirm the fighter accelerates and moves faster. Add a second finger on the same strip, drag across centre, release the owner while keeping the second finger down, and confirm no speed gain, transfer or navigation. Lift and press again to regain control. |
| 05 | Have players push toward each other and swap sides and roles. Confirm similar response, sustained forward pressure against an idle rival, no visible overlap or passes through each other, and slowing after release. |
| 06 | Stay stationary. Confirm the ring holds for 10 active seconds, then shrinks smoothly and a stationary round draws at 30 seconds. In another round push a centre beyond the ring and confirm one point and a two-second next countdown after feedback. |
| 07 | Pause during countdown, mid-push during shrinking, and during round feedback. Confirm pose, timer, radius and score stay fixed. Use Home or app switching during a push, then reopen. Confirm active play needs Resume and previous touches cannot control either fighter. |
| 08 | Reach three Sumo points. Confirm no further round starts, Results show the score, and Play Again resets points and positions. Repeat replay and menu navigation rapidly. |
| 09 | Open Fishing Battle. Read each pond from its player's end. Confirm timer, top and bottom labels, action targets and Pause fit within the insets. |
| 10 | Start, hold a finger from countdown, and drag. Confirm neither holding nor dragging casts. Release and cast simultaneously with one fresh press per pond. Verify both show WAIT and then the visual bite cue. |
| 11 | Hold one cast finger down, and add another finger in that same pond. Confirm neither reels. Release the owner and use a fresh touch at the bite while the other player fishes independently. Confirm a valid catch changes only that player's score. |
| 12 | Reel early on one side, let the other fish escape, then cast again on each side. Confirm early and escape feedback, no points for either miss, and the next cast works after feedback. Catch several fish and compare labels, illustrations and point values. |
| 13 | Use Home or the app switcher during the countdown, during WAIT, at a visible bite, and during feedback in separate matches. Confirm the clock needs explicit Resume, WAIT and feedback preserve their remaining time, and the interrupted bite counts once as a miss. Confirm there is no new bite sound or vibration when the app pauses. Confirm stale touches never reel. |
| 14 | Let a bite span the end of the 45-second match and press after time expires. Check that scores stay fixed. Confirm high-score and draw results, catch and miss counts, best catch, and the empty state for a player with no catch. |
| 15 | Tap Play Again repeatedly. Confirm a fresh zero-score match, and return to the menu. Reopen Air Hockey and Tic Tac Toe and verify their drag and tap input still works. |
| 16 | Test Sound and Vibration both on and off. Confirm bite text and motion work with settings off, and equivalent bites use the same audible feedback with Sound on. Record OS support and device settings before evaluating haptics. |
| 17 | Background, force-quit and reopen with Airplane Mode still active. Confirm settings persist, the menu loads, and both new games start. |

Synthetic touch and desktop captures verify viewport wiring and layout. Device-specific touch delivery, actual safe areas, haptics and cue latency require these hardware checks.

## V0.5 automated and desktop validation

The independent Godot 4.7.2 headless run passed 580 checks with zero failures. The review preserved all 563 implementation checks, including the 461 V0.4 baseline checks, and added 17 checks. The 1,560 Sumo and 1,456 Air Hockey V0.4 production-solver stress scenarios passed with zero validation failures. Headless import and a 120-frame main menu startup also passed.

| Game | Sample per difficulty | Easy | Normal | Hard |
| --- | ---: | --- | --- | --- |
| Tap Battle | 100 ten-second matches | 23.68 mean, 22–25 | 47.81 mean, 46–50 | 78.14 mean, 77–80 |
| Reaction Battle | 1,000 decisions | 700.008 / 993.485 / 1,299.500 ms | 350.187 / 499.249 / 649.933 ms | 180.200 / 247.466 / 319.878 ms |
| Air Hockey | 100 rounds | 35 CPU goals, 62 benchmark goals, 3 without goal | 60 CPU goals, 11 benchmark goals, 29 without goal | 81 CPU goals, 4 benchmark goals, 15 without goal |
| Sumo Battle | 100 rounds | 44 CPU wins, 42 benchmark wins, 14 draws | 47 CPU wins, 40 benchmark wins, 13 draws | 53 CPU wins, 39 benchmark wins, 8 draws |
| Fishing Battle | 100 matches | 386.50 mean, 150–650, 46.0% catches, 563 misses | 1,195.00 mean, 700–1,800, 82.8% catches, 180 misses | 1,721.50 mean, 1,050–2,200, 93.1% catches, 44 misses |

Reaction values are minimum, mean and maximum. Each difficulty also exercised 490 inclusive draw outcomes and 10 timeout probes. All sampled matches reported zero invalid actions or physics violations. Fishing checked every cast against an independent player with the same opportunity seed and found zero sequence differences. Unfinished Fishing attempts at cutoff are included in total casts and excluded from misses.

For Air Hockey, the puck starts in seeded attacking, approaching and retreating poses. The benchmark uses a capped paddle with periodic aiming and varied aim offsets. A round ends at its first valid goal or after 18 active simulation seconds. Neutral recoveries were 50, 106 and 118. In 36 added stationary top-rail scenarios, the CPU reached the puck in every case without an invalid pose or neutral reset. Sumo starts from rotated, varied separations and uses four repeatable benchmark styles with different steering intervals and strengths. Sumo draws in this benchmark were all timeouts. In 48 added Sumo scenarios with oblique blockers near the shrinking rim, every initial recovery steered inward and no CPU fighter rang out. Same-step double exits are exercised in the V0.4 production stress suite. Benchmark outcomes vary with opponent tactics and do not estimate human win rates.

Hard Tic Tac Toe explores every legal human response and every equally optimal CPU choice. With the human starting, there were 17,434 position visits, 2,528 CPU wins and 3,584 draws. With the CPU starting, there were 26,886 visits, 7,056 CPU wins and 3,584 draws. Both starting orders had zero CPU losses and invalid moves. Position visits include repeated board positions reached through different move orders. A separate bitboard oracle visited all 5,478 distinct reachable positions for each starting side, including lines with non-optimal CPU play. It checked 2,097 CPU turns when the human started and 2,423 when the CPU started, with zero illegal or suboptimal choices.

The simulation batch, including the Tic Tac Toe traversal, took 4.490 seconds of elapsed desktop time in the final Godot 4.7.2 headless run on Apple M3 with macOS 26.6.2. This timing includes the seeded cohorts, original Hard traversal and additional physics scenarios. The independent bitboard oracle ran separately. Mobile frame timing remains unmeasured.

The native macOS probe opened all six games in both modes, used the difficulty controls, checked upright CPU labels, checked that local two-player labels still face opposite ends, and reached human-win, CPU-win and draw screens. It also checked difficulty-preserving replay and returning to mode selection. The captures show actual app scenes at 390 × 844, 320 × 568 and 690 × 920 with simulated insets. Injected clocks and controlled match setup made the captures repeatable. [V0.5 macOS captures](screenshots/v0.5/)

## V0.5 release acceptance record

| Check | Status |
| --- | --- |
| Overall physical iPhone and iPad validation | Successful, as reported by the user |
| Fishing Battle CPU stops acting at the 45-second cutoff on physical devices | **Individually unconfirmed** |
| Automated checkpoint | 580 of 580 checks passed, including both production-solver stress suites, all seeded AI benchmarks and both Hard Tic Tac Toe verification methods |
| Release status | **Accepted for continued development** |

A separate headless probe used the live solo Fishing Battle scene with an injected clock and a bite spanning the cutoff. The CPU reeled successfully at 44.999999 seconds of active play. The scene did not evaluate a CPU action at 45.000000 or 45.000001 seconds. Further clock advances and action requests left the score unchanged, and Results displayed that score. These automated observations leave the corresponding physical-device item open.

## V0.5 iPhone and iPad acceptance

Export version 0.5.0 from Godot 4.7.2 using matching iOS templates. Confirm both Xcode target versions and install the Debug build on a physical iPhone and a physical iPad. Run the items on both devices, in portrait, and record the device model, OS version, build, individual results and any observable timing or input issues. Use two people for the local play checks. [iOS build guide](IOS_BUILD_GUIDE.md#v05-export)

1. Enable Airplane Mode and relaunch. From all six game cards, open Local Two-Player and Single Player. Verify Easy, Normal and Hard are available, CPU and difficulty labels are readable upright, the touch targets fit the actual safe area, and each game opens offline.
2. On a fresh installation or with app settings reset, verify Easy is highlighted. Select Hard, force-quit and relaunch, and verify Hard is remembered. Finish a match, replay twice at the selected difficulty, and use Change Mode or Difficulty to start the same game at a different level.
3. In each solo game with separate player regions, tap and drag in the CPU region during active play. Verify the CPU never responds to those contacts and the human controls still work. In Tic Tac Toe, tap repeatedly during the CPU turn and verify no extra human mark is placed.
4. Play Tap Battle at all three levels. Watch for a stationary CPU during countdown, a steady rate during play, and a fixed final score. Pause during play and resume. Verify there is no queued tap burst or stale tap on Resume. Repeat by backgrounding and returning at different points in the cadence.
5. Play Reaction Battle at each level. Wait through red and yellow, compare CPU reactions with the green cue, try a human false start, and verify scores update once. Switch apps after green and verify Restart Round cancels the previous CPU response.
6. Play Tic Tac Toe at each level. Try early wins and forks. Replay and let the CPU open the next board. Verify the delay, legal opening and series counters. Background during thinking and verify the board stays put until Resume.
7. Play Air Hockey at all three levels. Observe defensive recovery, returns near side walls, and attempts to reach a stationary puck at the CPU top rail. Verify the CPU paddle stays wholly in its half. Pause or switch apps during fast play and verify the pose is held and play resumes through the existing countdown.
8. Play Sumo at all three levels. Verify there is only one interactive joystick in solo, the CPU moves and pushes with ordinary physics, and both fighters obey the shrinking boundary. Try pushing the CPU toward the rim from an angle and observe its inward recovery. Interrupt during a collision or round feedback and verify replay or resume clears previous steering.
9. Play Fishing at all three levels. Verify the CPU casts on its own, displays fishing feedback and scores only on valid catches. Switch apps during WAIT, BITE and feedback. Verify an interrupted bite counts once as a miss without a late catch and the CPU casts again after feedback. Check both sound settings and haptics where supported.
10. Check human win, CPU win and draw results. Confirm the score remains stable after match completion and Play Again resets game state. In Tic Tac Toe, Reset Match should clear the series while keeping the selected solo difficulty.
11. Play each game in Local Two-Player again. Verify opposing labels, simultaneous touches in the split-screen games, independent paddle or joystick ownership, and Tic Tac Toe turns and drag rejection. Check repeated exits and replays then relaunch with Airplane Mode still enabled.

Record playability and difficulty impressions from both devices. The release record above captures the aggregate device report and the individually unconfirmed item.

## V0.6 release acceptance record

| Check | Status |
| --- | --- |
| Physical iPhone and iPad acceptance | **PASS**. The user reported that all manual acceptance checks passed. |
| Fishing Battle solo computer cutoff | **PASS**, individually confirmed by the user on physical iPhone and iPad. The Computer stopped casting, reeling and scoring at the 45-second cutoff. This closes the V0.5 carry-forward. |
| Automated checkpoint | 785 passed, 0 failed. Godot 4.7.2 headless import and 120-frame startup passed. |
| Release readiness | **PASS** |

The checklist is marked from the user's acceptance report. The report supplied no device models, OS versions or device logs.

## V0.6 physical regression checklist

Install the 0.6.0 Debug build exported with Godot 4.7.2 and matching iOS templates. Verify both Xcode version fields. Run these items on a physical iPhone and iPad in portrait. Record the model, OS, build, difficulty or assistance level, and each result. [iOS build guide](IOS_BUILD_GUIDE.md#v06-export)

- [x] Open all six games in Airplane Mode. Confirm 1 Player, 2 Players, and Family Mode are available, Computer is readable upright, and the actual safe area leaves all controls accessible. On Family setup, verify the selected player and assistance level are marked and VoiceOver announces both controls clearly.
- [x] On first Family setup, confirm More Help is selected and Start needs an explicit Player 1 or Player 2 choice. Select each help level and compare the preview to the gameplay star and Results. Replay twice, change assistance from Results, then open 1 Player and 2 Players to check that help cleared.
- [x] Tap Battle. Make two clean taps at Little Help and confirm three displayed points. Hold and drag both contacts, then let the timer finish. Verify raw counts, rounded scores, and draws for tied totals. Repeat with the top player assisted.
- [x] Reaction Battle. Try a later assisted raw response that wins after adjustment, an effective tie, an early press, and an app switch during resolution. Compare raw and effective times. Confirm one result per round and Restart Round after interruption.
- [x] Tic Tac Toe. Test winning and blocking hints and Super Help on both sides. Verify the hint never places a piece, disappears on the other turn, and follows the alternating starter on replay. Background during a hint and confirm the board and input recover on Resume.
- [x] Air Hockey. Test the larger paddle and smaller defended opening with both players receiving Super Help. Drag to the centre line, skim each post and score cleanly through both pockets. Background during a fast shot and confirm the original resume countdown and stable score.
- [x] Sumo Battle. With each player assisted in turn, compare starting movement and ordinary pushes. Check near-rim contact during shrinking and pause during a collision. Confirm a frozen timer and no score while paused.
- [x] Fishing Battle. At each assistance level, try a reel after the ordinary bite window, switch apps during a bite, and verify that Stats count a miss once and keep scores at cutoff.
- [x] **Fishing Battle solo computer cutoff**. On a physical iPhone and iPad, start 1 Player and play until the 45-second active timer expires. Repeat as needed to observe the computer waiting for or reacting to a bite near zero. Verify that it makes no new cast or reel once time expires and that its score and catch statistics stay fixed while Results is open. Record the device model, OS, build, difficulty and individual result. The user reported this carry-forward item passed in V0.6.

## V0.6 automated and desktop validation

The independent review and the release checkpoint each passed 785 checks with zero failures on Godot 4.7.2. It preserved all 753 V0.6 implementation checks, including the 580 V0.5 baseline checks, and added 32 checks. Headless import and 120-frame startup passed. The original 1,456 Air Hockey and 1,560 Sumo physics scenarios passed with zero validation failures.

| Family production-solver suite | Scenarios | Results |
| --- | ---: | --- |
| Air Hockey | 1,200, each with a reflected counterpart | 204 wall impacts, 204 paddle contacts, 198 post contacts, 990 valid goals, 198 neutral recoveries and 198 invalid-goal probes rejected. Zero escape, pose, speed, unpowered energy growth, scoring, symmetry or unresolved failures. |
| Sumo Battle | 1,200, each with a reflected counterpart | 654 contact steps, 198 double exits, 198 single exits, 198 pause probes and 396 round resets. Zero non-finite states, overspeed, overlap, tunnelling, energy gains during unpowered contact, invalid scoring or symmetry failures. |
| Air Hockey independent two-paddle pursuit | 3,600 | 350 legal goals and 3,250 neutral recoveries. Zero invalid starting fixtures, poses, speed violations, invalid goals or duplicate scores. Both scripted paddles deliberately pursued the same puck to force contact and recovery in a targeted extreme-condition benchmark. |

Each suite exercises all three help levels and both assisted players. Hockey measures mirrored position and velocity to 0.085 units and 0.12 units/s. Sumo uses 0.035 units and 0.025 units/s. These are deterministic production-solver scenarios. The two-paddle pursuit tallies characterize scripted stress conditions. No real-player recovery rate was measured. Keep the benchmark for future gameplay experience review. Event counts include events within a scenario and are not counted as separate scenarios. Scene integration independently exercises actual input dispatch, pause and inactive Resume, match results, navigation, replay, and all setup selections.

Effectiveness checks compare actual rule outcomes and solver geometry. They cover raw taps versus effective points, the 280 ms versus 520 ms Reaction case with 300 ms assistance, legal voluntary hints, per-paddle acquisition and per-end goal clearance, unequal-mass impulse and acceleration, and valid catches after the normal Fishing bite window expires. These fixtures verify the effect of assistance. They do not estimate human win rates or enjoyment.

The review also confirmed that a straight shot through the ordinary goal is deflected by the smaller defended opening for each assistance level and player. An independent bitboard oracle verified 4,520 Super Help decisions per starting order, with zero illegal or suboptimal hints. Reaction tests now cover an opponent pressing at the exact green timestamp, the last eligible raw tie for each allowance and side, and an unanswered round at the five-second deadline.

The existing solo AI benchmark outputs matched the V0.5 baseline. Hard Tic Tac Toe again had zero losses in both exhaustive traversals, visiting 17,434 positions with the human starting and 26,886 with the computer starting. The independent bitboard oracle found zero illegal or suboptimal choices in 2,097 and 2,423 computer turns. The solo Fishing scene accepted computer casts and reels scheduled one microsecond before 45 seconds. At 45 seconds and one microsecond after, it evaluated neither action. Later requests left attempts, catches, and scores unchanged. The user confirmed the corresponding physical-device check at the V0.6 release checkpoint.

Native macOS validation opened all six games in all three modes, verified Computer wording and opposing local player labels, selected each assistance level, and exercised Family Mode, Results, Replay and Change Assistance. Screenshots use production scenes with controlled time and simulated safe areas. [V0.6 application screenshots](screenshots/v0.6/)

## V0.7 release acceptance record

The user reported successful V0.7 acceptance on physical iPhone and iPad, with all **58 of 58** items on the user-facing manual checklist marked passed. The grouped procedures below reflect the aggregate report. Device models, OS versions and device logs were not supplied.

The release checkpoint passed **1,024 checks with zero failures** in both headless and native macOS runs on Godot 4.7.2. Headless import and 120-frame startup passed. The separate recovery probe passed seven phases across six forced exits. [Independent review and probe limits](#v07-independent-review)

## V0.7 iPhone and iPad acceptance

These grouped procedures summarize the device checklist covered by the user’s 58-of-58 acceptance report. For a future rerun, install the 0.7.0 Debug export on both physical devices, repeat the scenarios with connectivity turned off, and record the model, OS version, build, and any reproduction steps.

- [x] On the narrowest available phone and on iPad in portrait, open the home menu, scroll to all six game cards and Settings, and open Tournament. Check the safe area, text, touch targets, VoiceOver focus and selected states.
- [x] Preview Quick, Family and Grand Cups. Verify 3, 5 and 6 distinct games, reshuffle before starting, and verify the displayed order during play.
- [x] Complete a Quick Cup in 1 Player. Confirm one Easy, Normal or Hard selection applies across games and participants appear as You and Computer. Repeat setup with the other difficulties.
- [x] Complete a Grand Cup in 2 Players. Verify all six full games count once, including one completed Tic Tac Toe board and each multi-round game's full match. Check simultaneous touches and that a game waits for Next Game even after either player secures the lead.
- [x] Complete a Family Cup. Confirm the displayed help is applied to the selected player. Repeat setup with the other assisted player and the other help levels. Open a standalone game afterward and verify a clean configuration.
- [x] Verify a win awards 3 points and a draw awards 1 per participant. Check game-by-game summaries, raw scores, standings, championship totals, Joint Champions in local play and Tournament Draw in solo play.
- [x] Background during countdown and active play. Return to the same game state and verify the normal pause behaviour. Pause during solo Fishing and verify the Computer stays inactive, then confirm it stops casting, reeling and scoring at 45 seconds.
- [x] Force-quit immediately after a game opens and during active play. Reopen and choose Resume Tournament. Verify the same slot restarts at its initial state and no points were added.
- [x] Force-quit after a result appears, while viewing standings, after pressing Next Game, and at final completion. Verify each committed result appears once, no slot is skipped, and the final championship remains accessible.
- [x] Use Exit Tournament, dismiss it, and check that VoiceOver or keyboard focus returns to the opener. Then use Save and Exit from a game and from standings. Verify the resume prompt and progress. Confirm End Tournament only after the second prompt and verify Resume Tournament disappears.
- [x] Rapidly press Start, Next Game and Play Again. Verify one scene opens at a time. Championship Play Again reuses the setup and sequence with zero points. New Tournament allows a different setup.
- [x] Recheck standalone replay, 1 Player, 2 Players, Family Mode, Air Hockey and Sumo input, and navigation out of every game.

## V0.7 automated and desktop validation

The deterministic tournament simulations use injected final scores to stress orchestration and disk recovery. The production-scene tests complete real rule transitions through controlled clocks, board moves and solver fixtures. Desktop captures, when available, use the running Godot application and synthetic window sizes.

The V0.7 headless suite passed **985 checks with zero failures** on Godot 4.7.2. It preserved all 785 V0.6 checks and added 200. Headless import and the 120-frame startup smoke test passed. The 30 configuration simulations and 100 additional seeded flows passed and reached all six games. Recovery fixtures covered interrupted writes, rejected saves, retry without duplicate scoring, and restoration before launch, during a game, after a committed result, and at final completion.

The original 1,456 Air Hockey and 1,560 Sumo stress scenarios passed along with 1,200 Family Mode scenarios per solver and all 3,600 Air Hockey pursuit scenarios. The pursuit benchmark again recorded 350 legal goals and 3,250 neutral recoveries under scripted extreme conditions. AI benchmark output matched V0.6. The Hard Tic Tac Toe oracle found zero illegal or suboptimal decisions in 2,097 turns with the human starting and 2,423 with the Computer starting. The exhaustive Hard strategy lost zero games. The Family hint oracle checked 9,040 Super Help decisions with zero illegal or suboptimal choices. The solo Fishing scene again enforced the exclusive 45-second cutoff.

The native macOS run also passed all 985 checks. It captured 13 views at narrow phone, standard phone, and tablet window sizes, including the home screen, setup, sequence, all three match modes, standings, championship, Joint Champions, resume and exit confirmation. [V0.7 application screenshots](screenshots/v0.7/)

## V0.7 independent review

Godot 4.7.2 headless import, the 120-frame startup smoke test, and the complete regression suite passed. The review preserved all 985 existing checks, including the 785 V0.6 checks, and added 39. Final headless result **1,024 passed, zero failed**. The physics stress counts and seeded AI benchmark outputs matched the implementation validation. The Hard strategy and independent Super Help hint oracle also passed again.

The 130 existing orchestration scenarios covered all 30 cup, mode, difficulty and assistance configurations plus 100 seeded flows. The review added 27 seeded scenarios covering all win and draw distributions across six orderings of Tap Battle, Tic Tac Toe, and Fishing Battle. Every run verified persisted totals and rejection of stale and duplicate results. The production-scene suite separately covered all six games, including a late completion callback after confirmed abandonment and a failed final Fishing result save that succeeded on background retry.

The independent macOS subprocess probe passed seven phases across six forced exits. It restarted the live slot with a fresh attempt, ignored a deliberately truncated temporary file, restored committed points on the standings boundary, and restored the completed cup without replaying it. The partial write and write failures were controlled fixtures. The probe did not interrupt the production rename syscall, simulate a power loss, or exercise iOS suspension.

The fresh native macOS run also passed 1,024 checks and captured 13 views at phone and tablet window sizes. Visual review covered setup selection, game order, standings, the exit dialog and the home resume entry. Physical touch, safe areas, VoiceOver and OS lifecycle acceptance were subsequently covered by the user-reported iPhone and iPad checklist.

## V0.8A presentation checks

Use the 0.8A development build on physical iPhone and iPad. In portrait, check the six home cards, Settings and Resume Tournament at the narrowest available layout. Inspect title wrapping, bottom scrolling, safe areas, focus order and VoiceOver announcements throughout standalone setup, Family setup, tournament preview, standings, results and destructive exit confirmation. Verify that pressing Back or Cancel restores the expected focus and that rapid taps navigate only once.

Turn Reduced Motion on in Settings, leave and reopen the app, then recheck menu transitions, the exit dialog and championship presentation. Verify that the selected state and preference persist and that match timers, scoring and tournament recovery behave as in V0.7. Physical VoiceOver and touch acceptance were pending during V0.8A.

The desktop gallery renders real navigation scenes from identical scripted actions before and after. Its tournament standings and championship use controlled result fixtures. Reproduce with a graphical Godot session using `godot --path family-battle res://tests/visual/menu_gallery.tscn -- /absolute/capture/directory`. [Before gallery](screenshots/v0.8a/before/) · [After gallery](screenshots/v0.8a/after/)

V0.8A retained all **1,024** V0.7 checks and added **23** for settings migration, theme contrast, narrow and tablet layouts, route guards, reduced motion, result presentation and dialog focus. The headless run on Godot 4.7.2 passed **1,047 checks with zero failures**. Headless import and 120-frame startup passed. Standard and Family Mode physics, Air Hockey pursuit, seeded AI, Minimax, hint verification, and all tournament integration and recovery suites passed.

The foreground native macOS run also passed 1,047 checks with zero failures. Visual review used the narrow phone, standard phone and tablet gallery captures. The narrow home and difficulty screens were adjusted after reviewing text wrapping in the first capture.

## V0.8B gameplay presentation

Run the two-player, Computer and Family variants on physical iPhone and iPad. Repeat with Reduced Motion, sound off and vibration off. Check that accepted taps respond without dropping input, Reaction Battle green appears without a preceding sound, Tic Tac Toe still requires deliberate moves, and Hockey and Sumo effects leave the ball, paddles, fighters and boundaries easy to read. Time the Fishing bite response against the visible cue and verify that a missed or interrupted bite behaves as before. Confirm that results and tournament transitions respond during celebration and retain saved progress after relaunch.

### Tuning review

Air Hockey’s 3,250 recoveries in 3,600 adversarial pursuit scenarios characterize the deliberately extreme benchmark. The production-solver sample used twelve moderate-speed shots from midfield into open goal lanes with defenders outside the shooting path. All twelve reached the intended goal with no neutral reset. This sample is limited to open lanes. No solver defect was confirmed or addressed. On devices, observe rallies with intermittent contact and compare how often the explained neutral reset interrupts play.

Sumo’s seeded benchmark uses four scripted opponent patterns with different strengths, reaction intervals, aim error and edge recovery. Current difficulty changes decision interval, joystick strength, aim error, recovery margin and tactics. Hard also leads the opponent’s motion. The 44, 47 and 53 wins in 100 rounds per difficulty do not establish a human difficulty curve. Tuning is retained. On devices, compare recovery and repositioning in Easy, Normal and Hard against beginners and experienced players.

### Visual evidence

The gameplay gallery captures matching Ready, active and result states through real routes, plus controlled Family and Computer play, impact and goal, shrinking arena and ring out, bite and catch, championship and Reduced Motion. The two silent clips are viewport recordings of scripted fixtures. Capture with a graphical Godot session using `godot --path family-battle res://tests/visual/gameplay_gallery.tscn -- /absolute/capture/directory`. [Before gallery](screenshots/v0.8b/before/) · [After gallery](screenshots/v0.8b/after/) · [Viewport clips](screenshots/v0.8b/clips/)

Godot 4.7.2 passed all **1,070 checks** in both headless and foreground native macOS runs, with zero failures. All **1,047** V0.8A checks were preserved and **23** gameplay feedback checks were added. Headless import and the 120-frame startup smoke test passed. Physics, AI, Minimax, hints, all 157 tournament flows and persistence coverage passed. The gallery recorded 24 before and 24 after screenshots.

On an Apple M3 macOS host using the Compatibility renderer, the 768 × 1024 Family Hockey scene took 1,000.4 ms for 120 post-draw callbacks after a 12-frame warm-up. The measurement used the active game with normal physics, display pacing and no frame readback during the sample. It is a short desktop observation, with mobile frame rate, timing precision, audio loudness and physical haptics still to verify.

## V0.8C iOS acceptance

- Install the signed 0.8.0 build on a physical iPhone and iPad using the existing signing setup. Verify the home-screen icon at regular size and in small settings or Spotlight contexts.
- Cold-launch after termination. Check for a clean storyboard-to-home transition, no unintended flash, no artificial delay, and correct Resume Tournament availability.
- Upgrade from V0.7 without deleting the app. Verify stored settings and an unfinished cup resume with their existing values and committed results.
- Measure startup, frame pacing, memory and energy on representative supported hardware, with and without Reduced Motion. Check busy Hockey rebounds, Sumo shrink, simultaneous Tap Battle input, and Fishing bite cues and cutoffs.
- Verify sound, vibration, focus, VoiceOver, player-facing text, touch targets and safe areas. Confirm local offline play and all six routes after export.

The implementation checkpoint verified iOS resources in both unsigned templates, including pack startup and six game routes. Physical icon rendering, device performance, and App Store download size remain unverified. [Performance and export report](PERFORMANCE_REPORT.md)

On Godot 4.7.2, the headless and native macOS suites each passed **1,073 checks with zero failures**. V0.8C preserved all 1,070 V0.8B checks and added three HUD-boundary regression checks. Import, 120-frame startup, both exported PCK smoke tests and all six packaged game routes passed. The full physics, AI, Minimax, hint, tournament, persistence and presentation suites passed. [V0.8C native screenshots and generated icon](screenshots/v0.8c/)

## V0.8 stable release acceptance

The user reported successful overall V0.8 acceptance on physical iPhone and iPad. This record reflects the aggregate report. Individual checklist results, device models, measurements, screenshots, and logs were not supplied.

The release checkpoint on Godot 4.7.2 passed **1,102 automated checks with zero failures**, including the standard and Family Mode physics suites, AI and hint checks, all 157 tournament scenarios, and production integration across all six games. Headless import, 120-frame startup, and the seven-phase forced-exit probe passed. Fresh Debug and Release exports opened all six games from their 389,900-byte resource packs. The probe used a deliberately truncated temporary file and did not interrupt the production rename operation itself. [Performance and build report](PERFORMANCE_REPORT.md)

## V0.8 independent device acceptance

For a future rerun, use the signed 0.8.0 build on a physical iPhone and iPad. Record device, OS, build, Reduced Motion state, and actual results. Repeat an offline session with network connectivity disabled.

### Objective checks

- [ ] Install over V0.7. Verify both retained settings and an unfinished tournament resume with the expected scores and next game.
- [ ] Inspect the home-screen and small Settings or Spotlight icon. Cold-launch after termination and verify that launch art hands off to Home without a blank flash or artificial delay. Verify Resume Tournament when applicable.
- [ ] In portrait, inspect the safe areas, text, touch targets and ability to reach the last control on Home, all setup screens, all six games, results, settings and tournament screens. Check the narrowest supported phone and an iPad.
- [ ] Use VoiceOver on each form factor. Verify meaningful player and action names, including Start changing to Resume or Restart Round, Next Round, and retry-save focus after dismissing an error. Verify checkmarks and selected states still communicate the choice.
- [ ] Play all six games with two physical touches. Verify that Tap Battle counts rapid legal taps, Reaction uses one immediate shared green signal, Tic Tac Toe rejects accidental drags and double input, Hockey and Sumo respect their boundaries, and Fishing shows its bite immediately and stops at 45 seconds. Check Assisted and Computer variants.
- [ ] Check the six games with sound and vibration enabled, then disabled. Verify that Reaction has no anticipatory green cue and Fishing does not reveal future opportunities. Observe haptics only on supported hardware.
- [ ] Enable Reduced Motion and repeat after relaunch. Essential cues and score acknowledgement remain visible. Pause and background each game during action or countdown. Verify that stale effects, touches and Computer actions do not carry over.
- [ ] Replay, advance, and exit tournaments with rapid taps. Confirm the score saves before celebration, a blocked save cannot advance, and retry or relaunch restores the expected completed result. Force-quit during a match and after a committed match.
- [ ] Measure sustained frame pacing, memory and heat during several consecutive busy matches. Include Hockey contacts, Sumo shrink, rapid taps and Fishing bites. Record actual device observations instead of extrapolating desktop results.

### Subjective observations

- Compare Easy, Normal and Hard with new and experienced players. Record where the difficulty steps feel too small or too abrupt. Scripted benchmark wins are a reference for regression only.
- Play Family Mode with each assistance level. Ask players whether the assistance is understandable, noticeable and acceptable. Record any cues or effects that feel distracting.
- Observe regular two-paddle Hockey rallies and note whether a neutral reset interrupts an otherwise playable rally. Keep these observations separate from the adversarial pursuit benchmark.
- Assess how comfortable the type, player orientation, sound, vibration and celebrations feel in a full cup.

### Review limitations

Native macOS uses real application scenes at simulated phone and tablet window sizes. The user subsequently reported overall physical-device acceptance. Device-level measurements and itemized results remain unavailable. The forced-exit probe uses a deliberately truncated temporary file and does not interrupt the production rename operation.

The independent review preserved all 1,073 V0.8 implementation checks and added 29. The headless and native macOS suites each passed **1,102 checks with zero failures**. The new cases exercised all six games in all three standalone modes in a narrow desktop window, and covered dynamic accessibility names, animation cancellation, and the save-error retry dialog. The production tournament suite, seven-phase forced-exit probe, physics, AI, import, startup and both unsigned iOS exports also passed. [Final native gallery](screenshots/v0.8-review/)

## V0.9A monetisation validation

### Desktop and automated evidence

- The V0.8 baseline ran at 1,102 checks before changes. V0.9A adds 78 checks for free and verified access, launch and replay decisions, seeded Quick Cup eligibility, protected saves, purchase states, gate retry and interruption, and verified restore and revocation.
- Godot 4.7.2 passed **1,180 checks with zero failures** in both the headless and native macOS suites. Headless import and 120-frame startup passed. A separate macOS Release build rejected mock activation and exposed only the four free game routes. The unsigned iOS Release pack excluded the mock provider and test harness.
- The existing stress suites cover 1,456 standard Air Hockey scenarios, 1,560 standard Sumo scenarios, 1,200 Family Mode scenarios per solver, and 3,600 two-paddle Air Hockey pursuit scenarios. The pursuit scripts deliberately force puck contention. Their recovery count does not estimate a human-player recovery rate.
- Existing AI checks cover the seeded benchmarks, 4,520 oracle-checked Hard Tic Tac Toe decisions, 9,040 Super Help hints and the exclusive 45-second solo Fishing cutoff. Tournament checks include 30 configuration combinations, 157 scenarios in total, and live production scenes for all six games with verified mock ownership.
- The separate recovery probe used seven phases across six forced macOS process exits. It used a deliberately truncated temporary file. It did not interrupt the production rename operation.
- The captured screens are from the running Godot macOS app at simulated mobile sizes. Images of simulated purchases are marked Mock store. [V0.9A gallery](screenshots/v0.9a/)

### Physical iPhone and iPad checks for the native integration

These checks are pending for V0.9A. Mark device outcomes only after observing the relevant signed build.

| ID | Check |
| --- | --- |
| 01 | Open a clean installation offline. Confirm that no purchase prompt appears and that the four free games and all three Free Quick Cup modes work without a connection. |
| 02 | Test a small iPhone and an iPad in portrait. Confirm safe-area margins, scrolling, large controls, the numeric keyboard, and VoiceOver focus and announcements through gate, paywall and dismissal. |
| 03 | Tap each locked game and both locked cups. Cancel or enter a wrong answer, then try again after the retry delay. Background the app while the prompt or paywall is open. Confirm each return requires a new protected entry. |
| 04 | Check Apple's price for two storefront locales. Use Apple’s purchase confirmation for a successful purchase, a cancellation and an Ask to Buy or pending case. Confirm only a verified transaction removes the locks. |
| 05 | Restore on another installation and verify offline access across a force-quit and relaunch after ownership has been verified. Test unavailable product information and an account with no purchases to restore. |
| 06 | Upgrade during a saved Quick Cup. Verify its original order, completed results and next game, and confirm a newly created Quick Cup can draw from all six games. |
| 07 | Revoke ownership during a premium match. Finish that match and verify no duplicate result. Verify premium replay and the next protected cup game are blocked, save data is preserved, restore can recover the original cup, and abandonment requires explicit confirmation. |
| 08 | Launch a signed Release build with the debug flag where test instrumentation permits. Verify no mock UI, price or ownership can be enabled. |

## V0.9C independent release review

The V0.9C independent review recorded **CONDITIONAL PASS** while physical Apple Sandbox acceptance was pending. The stable checkpoint below supersedes that review status. [App Store Connect setup and device steps](APP_STORE_CONNECT_IAP.md)

| Validation | Result |
| --- | --- |
| V0.9B baseline | 1,196 passed with zero failures in headless and native macOS Godot. All 1,180 V0.9A checks were preserved. |
| V0.9C Godot regression | 1,201 passed, zero failures in headless and native macOS. Five regression checks cover malformed price, expiration, a stale revocation while pending, and stale tournament actions. |
| Native policy and ABI | Six Swift policy checks passed. A separate macOS process exercised the real GDExtension method dispatch and UTF-8 return with a test transport. |
| Startup, physics and AI | Headless import and 120-frame startup passed. All 1,456 standard Air Hockey, 1,560 standard Sumo, 1,200 Family Mode per solver and 3,600 pursuit scenarios passed. Seeded AI results matched the baseline. All 4,520 Hard Tic Tac Toe decisions and 9,040 Super Help hints passed. The solo Fishing cutoff remained exclusive at 45 seconds. |
| Tournament and recovery | All 30 configurations and 157 scenarios passed. Production scene integration covered all six games. Seven recovery phases passed across six forced macOS exits. The probe deliberately truncated a temporary save and did not interrupt the production rename operation. |
| Xcode exports | Xcode 26.6 compiled and linked fresh unsigned arm64 Debug and Release builds. The Release app linked StoreKit and included the native extension. Godot excluded the mock, test harness, native test configuration and editor stub. The app icon matched the 1024-pixel master. The built plist retained iOS 15.0, portrait, and the iPhone and iPad families. |
| Desktop graphical QA | The reviewed gate, play options, unavailable state and mock grant were captured in Godot. [Gallery](screenshots/v0.9c/) |
| Xcode-local StoreKit | The Debug and Release XCTest scenarios each passed on an iOS 18.4 iPhone 16 Pro Max simulator. Debug loaded the product, applied a verified local grant, finished the transaction, then returned to Free Edition after verified refund. Release rejected a verified Xcode-local transaction. Apple's live storefront and App Store Connect were outside these tests. |

The App Store Connect product, live localized prices, real payment confirmation, physical offline relaunch, Ask to Buy, Family Sharing, TestFlight and production App Store purchase behavior all require device or distribution acceptance. The temporary XCTest host emitted Godot cleanup errors after the tests passed. The same errors reproduced in a V0.8 control build that has no StoreKit bridge. At the independent review, signed physical-device lifecycle acceptance was still pending. The target Australian price remains AUD 2.99. Kids Category review and iOS VoiceOver acceptance remain open.

## V0.9 Home card order

On physical iPhone and iPad, verify Home reads Tap Battle, Air Hockey, Tic Tac Toe, Fishing Battle, Reaction Battle, then Sumo Battle. In the two-column layout, verify pairs are Tap Battle and Air Hockey, Tic Tac Toe and Fishing Battle, then Reaction Battle and Sumo Battle. Follow the cards with VoiceOver in reading order. Confirm the final two cards open the grown-up gate in Free Edition. After a verified Sandbox unlock, confirm their locks disappear and all six cards stay in place. Reopen Home and confirm the order persists.

Nine targeted checks bring the suite to 1,210 checks with zero failures in both headless and native macOS Godot. The desktop checks cover visual order, keyboard focus in both directions, lock and accessibility labels, correct game routes, and an in-place mock unlock. The tournament checks cover the ordered eligible pools, seeded Free Quick Cup selection, and preservation of a saved cup during upgrade. The six Swift policy checks, headless import and 120-frame startup also passed. At the time of the Home ordering review, physical Apple Sandbox acceptance was pending. [Home layout captures](screenshots/v0.9-home-order/)

## V0.9 stable release checkpoint

**Release readiness: PASS.** The user confirmed the three results below. No separate item-level report, device model, OS version, storefront, or device logs were supplied.

| User-reported physical acceptance | Result |
| --- | --- |
| Verified Apple Sandbox purchase of Full Game | PASS |
| Fully offline cold launch retained the purchased entitlement | PASS |
| Offline entitlement checklist | 12 of 12 passed, reported in aggregate |

The reported device was physical. Separate iPhone and iPad outcomes, Home VoiceOver, cross-device restore, restore after reinstall, isolation of an unpurchased account, pending purchases, Sandbox refund and revocation, Family Sharing, TestFlight, and production purchases remain unconfirmed. Xcode-local simulator results are recorded separately. [Procedures for remaining device cases](APP_STORE_CONNECT_IAP.md)

| Checkpoint validation | Result |
| --- | --- |
| Godot 4.7.2 | All 1,210 checks passed with zero failures in each of the headless and native macOS runs, including nine Home order checks. Headless import and 120-frame startup passed. |
| Physics and AI | 1,456 standard Air Hockey, 1,560 standard Sumo, 1,200 Family Mode scenarios per solver, and 3,600 Air Hockey pursuit scenarios passed. Seeded AI results matched the baseline. All 4,520 Hard Tic Tac Toe decisions and 9,040 Super Help hints passed. |
| Tournament and persistence | All 30 configurations and 157 orchestration scenarios passed. Seven recovery phases passed across six forced process exits. The recovery probe did not interrupt the production rename operation. |
| Swift and StoreKit | All six Swift policy checks and the GDExtension dispatch and UTF-8 smoke test passed. The Xcode-local Debug scenario delivered and finished a verified purchase and removed the entitlement after refund. The Release scenario rejected a verified Xcode-local transaction. |
| iOS exports | Fresh unsigned arm64 Debug and Release builds compiled and linked. Verified version 0.9.0, iOS 15.0, iPhone and iPad portrait support, the app icon, and the existing bundle and signing settings. Release excludes development purchase tooling and local StoreKit configuration. |

The brief reports core Sandbox purchase and offline access passing. The remaining device scenarios are carried forward for App Store release preparation with Kids Category and App Review considerations. Offline refund and Apple Account change detection depend on StoreKit's available entitlement information. The XCTest teardown errors also reproduced in the V0.8 control build. Historical performance measurements were made on desktop, and unsigned bundle sizes describe local artifacts. [Performance report](PERFORMANCE_REPORT.md)

## V1.0 candidate acceptance

The V0.9 physical Apple Sandbox purchase and 12 offline entitlement passes remain the prior user-reported baseline. Carry forward the unconfirmed device cases and repeat the core flows with signed V1.0 builds and internal TestFlight. [V1.0 device checklist](V1_RELEASE_CHECKLIST.md#device-and-testflight-acceptance) · [Candidate validation](RELEASE_CANDIDATE_REPORT.md)

## V1.0 privacy and notices

Run these on the signed iPhone and iPad candidate. Physical status remains pending for this audit.

- [ ] With connectivity disabled, open **Settings → Privacy Policy**. At the default and largest available system text sizes, scroll through the local policy. Confirm its title, save and purchase disclosures, deletion guidance and both Back to Settings controls are readable and actionable.
- [ ] With VoiceOver on, navigate to **Privacy Policy**, open the page and confirm its content and return controls can be reached. Check **Open Source Notices**, scroll, dismiss the dialog and check focus before returning to Settings.
- [ ] Confirm that viewing the offline policy or notices never requires a purchase, the adult maths question, sign-in or a browser. The purchase and restore flows still use the grown-up check.
- [ ] When the public pages are authorized and deployed, verify the support and policy URLs over HTTPS without signing in. Confirm the published contact, policy date and privacy navigation.

## V1.0 final acceptance record

The final review passed 1,215 checks apiece in headless and native macOS runs, and the seven-phase recovery fixture passed across six forced exits. The V0.9 physical Sandbox purchase and fully offline cold launch remain prior user-reported evidence. The V1.0 signed iPhone, iPad and TestFlight outcomes are individually unconfirmed. Record each result with the build, device, OS, storefront and environment. [Per-item acceptance table](V1_RELEASE_REPORT.md#user-reported-acceptance)
