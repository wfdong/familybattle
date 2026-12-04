# Family Battle project instructions

## Product vision

Family Battle is BITCRAFT LABS’ lightweight mini-game collection for families, children, friends and adults. Two people can play together on a shared phone or tablet. Prioritize iPhone and iPad and keep the design portable to Android.

V0.7 adds offline tournaments to the six games, each of which supports solo, local two-player, and Family Mode. Implement future games and modes only when requested.

## Code and architecture

- Open `family-battle/project.godot` in Godot 4.7 stable. Use statically typed GDScript where practical, 2D, the Compatibility renderer and a 720 × 1280 portrait reference viewport.
- Put independent mini-game scenes and rules under `family-battle/games/<game_id>/`. Keep timing and scoring rules deterministic and independent of scenes, input events and wall-clock APIs.
- Keep Air Hockey physics local to the rink and Sumo physics local to the ring. Preserve the global physics rate. Share geometry between gameplay and drawing.
- Use the shared registry, session, result, SafeScreen and SceneRouter. Verify the registry marks a game playable only when it has a scene and supports the selected mode.
- Route tournament results through SceneRouter using the originating GameSession. Keep cup points independent of mini-game rules and write completed results before advancing.
- Keep persistent settings on the device with Godot-native storage and safe defaults for missing, damaged or invalid values. Keep gameplay offline. Avoid servers, authentication, tracking, ads, paid assets and external runtime dependencies.
- Use original geometric art, simple labels, high contrast, large controls and safe-area insets. Distinguish players with names and positions as well as colour. Keep the shared HUD upright and face the upper player's private labels toward that player.

## Input and lifecycle

- Use independent touch indices for split-screen games. Bind each contact to its initial region until release or cancellation. For turn-based boards, require a fresh deliberate gesture for each move. Suppress duplicate emulated mouse events in both input models.
- Clear touches on cancellation, gameplay pause, focus loss and scene exit. Require explicit action after interruption. Restart an interrupted Reaction Battle round and preserve the board and turn in Tic Tac Toe.
- Route CPU decisions through the same rule actions, paddle targets or joystick vectors as human play. Keep CPU randomness independent of gameplay randomness and advance CPU schedules only during live gameplay.
- Use Computer in user-facing text and accessibility descriptions. Family Mode assistance is chosen explicitly and fixed for the match. Apply it through existing rules or physics and disclose its effect in setup and results.
- Keep desktop mouse and key simulations distinct from real touchscreen tests. Use physical iPhone and iPad hardware before claiming device multitouch, safe-area or haptics verification.

## Testing and versioning

- Run `./family-battle/scripts/run_tests.sh` from the repository root, then launch the project and verify the main scene boots cleanly.
- Add a deterministic regression check when fixing a bug in state, timing, input, persistence or navigation. Include scene checks when a defect depends on wiring or layout.
- Version releases with semantic versions in `family-battle/project.godot` and record user-facing changes in `CHANGELOG.md`.

## Definition of done

The game boots without parser or runtime errors, supports normal menu-to-result play, replays with clean state and returns to the menu. Settings survive relaunch and unsupported modes are inaccessible. Automated checks pass with an accurate record of commands and results. Update architecture, manual QA and limitations when behavior changes. Preserve existing user files and leave commit or push operations to explicit user requests.
