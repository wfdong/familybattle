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

At the 3 December 2026 checkpoint, the user reported successful installation and testing on both a physical iPhone and a physical iPad. The individual checks below remain unrecorded.

## Physical-device checks

Run these checks on both an iPhone and an iPad. Use an iPhone with a display cutout to verify the upper inset. Simulators and desktop inputs can check layout or navigation but cannot certify physical multitouch or haptics.

1. Launch in portrait and check every screen. Verify settings and navigation remain outside the cutout and home indicator. Check that both tapping zones and scores are visible and that the upper label is readable from the opposite side.
2. Start a round and have two people tap opposite zones at the same instant. Both counters should increase. Hold one finger in each zone and verify that neither score repeats.
3. Hold one finger in one zone and tap another finger in the same zone. It should add no point. Lift the first finger while leaving the second finger down. It should still add no point. Lift and re-tap to score again.
4. Drag a scoring finger across the center, into the other player's zone, and release. Verify the drag scores nothing and a new tap on the original side can score. Test a press held from countdown and verify it produces no delayed points.
5. During countdown and during play, use the app switcher and wait at least five seconds. Return and confirm the game is paused, the timer is frozen and Resume is required. Switch out once while a finger is down. After Resume, verify a fresh tap scores on each side and a held or dragged touch adds no extra point.
6. Play in Airplane Mode. Verify that menu, settings, results and replay work. On a device with vibration enabled at OS and app level, check for a single short vibration at round end. Turn Vibration off and confirm it stays silent. Verify Sound separately and check both settings after a cold launch.
