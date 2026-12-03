# Architecture

The repository keeps the existing `family-battle/` Godot project in place. Project instructions, release notes and design documentation are at the repository root. Paths below are relative to `family-battle/`.

| Area | Responsibility |
| --- | --- |
| `core/` | Registry metadata, supported modes, session and result data, settings storage |
| `core/input/touch_router.gd` | Touch origin, contact ownership and desktop input translation |
| `autoload/` | In-memory app state, validated scene changes, settings and feedback |
| `scenes/` | Main menu, mode selection, settings, results and shared layouts |
| `games/` | Four independent game scenes, their input and presentation, and deterministic rules |
| `assets/` | App icon and the shared Godot theme. Other game icons and tones are generated in code. |
| `tests/`, `scripts/` | Headless checks and the executable test entry point |

## Navigation

The registry defines each game's ID, name, description, availability, scene path and supported modes. The main menu derives its cards from the registry. SceneRouter validates selections before changing scenes and rejects new requests while a scene change is pending. AppState carries the selection, active session and result across screen transitions. Replay requires a completed result and creates a fresh game scene and rule state. Tic Tac Toe opts into retaining its GameSession on replay. SceneRouter records each completed outcome once. The number of completed games, including draws, determines the next starter. Reset Match and returning to the main menu discard those counters. The shared Results page uses a final board snapshot for Tic Tac Toe and score cards for the other games.

## Input and timing

Tap Battle passes viewport-space player rectangles and input events to TouchRouter. The router records the origin for each contact, including ignored presses. Only a scoring press claims one of the two player slots. A second finger, a contact started before play, or a contact started in the shared control area cannot score until released and pressed anew. A drag leaves the original ownership intact. A release or cancellation frees only the matching slot, and pause or scene exit clears the full router. Touch-to-mouse emulation serves Godot menus and controls. The gameplay router filters events marked as emulated.

The scene advances TapBattleRules with elapsed time from a monotonic clock, including before scoring an input event. The rules consume three seconds of countdown, then ten seconds of play, including any elapsed time that crosses the countdown boundary. Pause accounts for elapsed time up to the interruption notification, then stops the clock and invalidates input ownership. Resume starts a new clock interval without changing the remaining duration. The finished game schedules results while it owns the current scene.

### Reaction Battle

The scene reuses TouchRouter for simultaneous input in separate regions. The model receives integer microsecond timestamps and the selected random delay. The scene supplies a monotonic clock and an injectable delay source. The normal state progression is READY → WAIT → ARMED → GO → RESOLVING → ROUND_RESULT or MATCH_RESULT. False starts move directly from WAIT or ARMED into resolution. A timeout moves from GO to ROUND_RESULT without points.

The scene issues red immediately, shows yellow after 0.5 seconds, and issues green after a random 1.0–4.5 seconds of yellow. Frame scheduling can extend the visible interval. The green timestamp is recorded when the scene issues the cue. An input callback cannot advance the light. The model keeps the first press per player and uses the earliest timestamp to set the inclusive 10 ms resolution window. Late callbacks cannot join the round just because the next frame has not yet settled it. Only in-window green presses appear in the result times. The window holds the current signal state and no point is granted twice. Pausing during any active phase clears those candidates and requires a fresh red/yellow sequence. Completed match points are preserved.

App callback timestamps measure delivery to Godot. OS input sampling, event batching, and display refresh can shift the measured time. The on-screen time starts at cue issuance, which can precede physical display presentation. This is a local game rule rather than a hardware timing measurement.

### Tic Tac Toe

A separate board input component commits a move on release in the original cell. Duplicate downs, cancelled gestures, drags, overlapping contacts and emulated mouse events never commit a move. Minor in-cell movement below the drag threshold is treated as touch jitter. The live board scene disables Godot's motion coalescing so an out-and-back drag cannot be merged into a stationary gesture. On exit the scene restores the previous input setting. [Godot input accumulation](https://docs.godotengine.org/en/4.7/classes/class_input.html#class-input-property-use-accumulated-input) Once a move is accepted, additional downs in the same Godot processing cycle cannot become a move. The pure rules then enforce the current turn, empty cells, winning lines before a full-board draw, and the terminal state.

The board stays square inside its available safe-area container. The final board is a copied result snapshot. The result board animates the winning line through its own scene processing with no detached timers. On interruption the scene retains the rules, clears pending contacts and requires **Resume**. A fresh gesture after the resume cycle is needed for the next move.

### Air Hockey

The scene runs the rink at a local 120 Hz in Godot's physics callback. The global project tick rate stays at its default. A single rink coordinate system drives drawing, touch transforms, paddle limits, and collision geometry. The rink scales uniformly inside SafeScreen margins.

AirHockeyRules owns countdowns, goals, serves, pause, and match completion. AirHockeyPhysics advances the puck and both paddles to the earliest collision in each step. Godot's native Geometry2D circle query sweeps in relative coordinates for both moving paddles and the posts. Rails and goal-pocket sides use swept planes. A physical contact takes priority in a tie with the goal plane. The puck must clear the whole goal line within the opening to score. Rail sweeps resolve a small tolerated overlap at contact. The scoring plane uses strict clearance and stops an invalid exit for neutral recovery before the puck leaves the rink. Explicit velocity bounds and stopping the striking paddle for the rest of its current step avoid passing through the puck when a strike reaches the puck speed cap. This local solver gives moving contacts and goal crossings a single event order without relying on overlap signals or the rigid-body CCD setting. [Godot Geometry2D](https://docs.godotengine.org/en/4.7/classes/class_geometry2d.html#class-geometry2d-method-segment-intersects-circle)

| Tuning | Value |
| --- | --- |
| Rink and disc radii | 660 × 990 units, puck 24, paddles 54, posts 9 |
| Goal | 231 units between post centres, 165 units of puck-centre clearance. The 52-unit drawn pocket holds the entire puck at the scoring plane. |
| Speed | 430 units/s serve, 1,800 maximum puck speed, 2,400 maximum paddle speed |
| Response | No gravity, wall restitution 0.95, paddle restitution 0.94, exponential drag 0.13/s |
| Countdowns | Three seconds for Start, 0.7 seconds of goal feedback followed by two seconds to serve, one second when resuming live play |
| Recovery | Below 45 units/s for two seconds, a 0.25-second persistent collision trap, or an invalid pose triggers a neutral reset with a 1.25-second countdown. |

The first serve randomly selects one of two mirrored directions. Its slight angle keeps it reachable from the default paddle position. Each goal reverses the serve. A neutral reset centres the puck, returns both paddles to symmetric starting positions and serves sideways, alternating the horizontal direction. A reset awards no points.

HockeyInput uses TouchRouter's accepted owner lookup. A fresh contact within 90 units of its paddle must begin in that player's half. The game keeps the grab offset and clamps the collision disc entirely inside its half. A released or cancelled contact stops the paddle. Mouse motion with the left button up also clears a stale mouse grab. Extra touches and cross-centre motion cannot acquire another paddle. Keyboard and pointer control are mutually exclusive per paddle. The scene disables Godot's motion accumulation during the game and restores the previous value on exit.

Focus loss, backgrounding, and manual pause stop the local simulation immediately. Resume requires both the application to be active and focus to have returned. A live interruption preserves the puck and its velocity until the resume countdown ends. A paused countdown or goal hold resumes with its remaining time. The scene clears paddle controls on interruption and exit. Shared audio plays rate-limited collision cues and separate goal and match cues. Goal haptics use the existing preference and device support.

The Godot 4.7.2 stress runner exercises the production solver directly. The 1,200 seeded scenarios recorded 11,514 impact steps, 1,232 goals (710 after resets), and 300 recoveries. The 256 additional grazing scenarios across all four posts recorded 523 wall-impact steps, 164 goals, and six neutral recoveries. Both runs found zero escapes, invalid or duplicate goals, non-finite puck values, overspeed events, invalid poses, or unresolved stalls. The grazing run also checked paddle bounds and per-step travel. Scene integration separately exercises Godot's live physics callback, scoring, pause and resume, and repeated replay and navigation.

## Layout and feedback

SafeScreen uses Godot's physical display safe area on mobile, converting it to viewport coordinates before applying content insets. The background extends edge to edge. Menu pages use a width limit and scroll as needed. The game menu uses two or three columns based on available width. In gameplay, a wrapper preserves the rotation of Player 2’s labels while the central controls stay upright. [Godot viewport transforms](https://docs.godotengine.org/en/stable/tutorials/2d/2d_transforms.html), [Godot display safe area](https://docs.godotengine.org/en/4.7/classes/class_displayserver.html#class-displayserver-method-get-display-safe-area)

SettingsManager loads `user://settings.json`. Booleans default to enabled if absent or invalid. Writes use a sibling temporary file. The save code closes and reads back the temporary file before replacing the saved file, so a short write leaves the previous file intact. Save errors are shown in Settings. AudioManager synthesizes WAV cues in memory and requests one end-of-round vibration on mobile when enabled. Android builds need the export preset’s VIBRATE permission for the pulse. Device hardware and OS settings determine whether the request produces feedback. [Godot vibration API](https://docs.godotengine.org/en/4.7/classes/class_input.html#class-input-method-vibrate-handheld)

## Add a mini-game

1. Add a typed rules model and a scene under `games/<game_id>/`. Keep timers and score logic testable by passing in elapsed time and player actions.
2. Extend SafeScreen for layout and reuse TouchRouter for region-based press scoring. If the game needs drag motion, use the existing contact origin to apply drag actions to the original player.
3. Set the registry entry’s implemented modes, availability and scene path together. Add any new supported mode to mode selection when it has a working game scene.
4. Finish the round by handing a GameResult to SceneRouter. Use a result snapshot when the result page needs game-specific presentation. Preserve the session on replay only when the game needs counters across completed boards.
5. Cover rules, input cleanup, focus interruptions and the scene flow. Check the actual controls and safe areas on both phone and tablet.
