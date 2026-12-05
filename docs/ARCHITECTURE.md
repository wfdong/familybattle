# Architecture

The repository keeps the existing `family-battle/` Godot project in place. Project instructions, release notes and design documentation are at the repository root. Paths below are relative to `family-battle/`.

| Area | Responsibility |
| --- | --- |
| `core/` | Registry metadata, supported modes, session and result data, settings storage |
| `core/input/touch_router.gd` | Touch origin, contact ownership and desktop input translation |
| `autoload/` | In-memory app state, validated scene changes, settings and feedback |
| `scenes/` | Main menu, mode selection, settings, results and shared layouts |
| `games/` | Six independent game scenes, their input and presentation, and deterministic rules |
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

## Sumo Battle

`SumoRules` owns round and match states. `SumoInput` uses the shared touch router for one pointer owner per region and keeps keyboard ownership separate. The first accepted input source for a player keeps control until released. Extra fingers are tracked without ownership or promotion. Moving a pointer across the centre does not transfer it. The joystick starts at the contact location within its strip, applies a radial dead zone, and caps the normalised analog vector at full travel. The game uses Godot's existing input accumulation setting because the latest drag position is the movement target.

`SumoPhysics` is a two-circle equal-mass solver. It advances in 120 Hz steps from the scene's Godot physics callback, with the global physics rate unchanged. It integrates bounded acceleration or braking, corrects overlap equally about the midpoint, and calls Godot's segment-circle query in relative space to find the first contact. An equal and opposite normal impulse shares contact momentum. The restitution is low and each velocity is constrained to the speed cap with a common normal speed when clamping would put the pair back into compression. The circular ring is a scoring boundary, so fighters can leave it. `SumoRules` evaluates both centres against the same radius after each step and before the timeout check. Both centres beyond that radius in the same step draw.

| Tuning | Value |
| --- | --- |
| Ring and minimum radius | 285 and 156.75 units |
| Fighter radius and starting positions | 49 units, centre Y ±130 units |
| Max speed, acceleration, and brake | 380 units/s, 1,440 and 880 units/s² |
| Restitution | 0.12 |
| Joystick travel and dead zone | 72 control units and 16% |
| Active time and shrink | 30 seconds at 120 Hz, smoothstep from 10 to 30 seconds |
| Ready countdown, round feedback, next countdown | 3 s, 1 s, 2 s |
| Match win | Three points |

`SumoArena` draws the ring from the rules radius with uniform scaling. Sumo consumes the elapsed time delivered by Godot’s physics callbacks in fixed steps. A pause preserves any partial step without adding paused time. The engine can still limit delivered physics time under a severe stall. Ring-out checks use scalar squared distances against the same radius used by the renderer, including during shrinking. Pause holds positions, velocities, remaining ticks, scores and shrink radius, and releases controls.

## Fishing Battle

`FishingRules` owns the shared countdown, 45-second active clock, paused state and result. Each `FishingPlayer` independently advances from CAST to WAIT, BITE and FEEDBACK. Each accepted cast consumes exactly one opportunity, including early, late or interrupted attempts. Each player starts a separate random generator with the same match seed. Every cast consumes one fish roll and one delay roll, so the nth opportunities match even when actions occur at different times. The scene injects its clock and match-seed source for deterministic tests.

The three-second countdown precedes active time. Scoring uses integer microseconds on a monotonic clock and accepts a fresh press at or after bite onset and strictly before the bite deadline and the 45-second cutoff. Large deltas advance through pre-existing deadlines. An unfinished opportunity at match cutoff awards no points and only counts as a miss if its expiry was strictly before cutoff. Timing represents engine callback timestamps. The actual sight and input latency also depends on display, event delivery and hardware. Waits range from 0.8–2.5 s inclusive and feedback lasts 0.5 s.

| Fish | Points | Window (s) | Weight |
| --- | ---: | ---: | ---: |
| Redfin | 50 | 1.80 | 35% |
| Rainbow Trout | 100 | 1.30 | 30% |
| Snapper | 150 | 1.00 | 20% |
| Murray Cod | 200 | 0.80 | 12% |
| Golden Fish | 300 | 0.65 | 3% |

The names and values describe gameplay. The Golden Fish is fictional. The pond, bobber motion and bite text are the primary cues. Both players share the same bite sound and supported haptic cue. Less urgent sounds yield while a bite is active. The left mouse button and A/L use the shared press router. Native mouse motion reporting the left button up also clears mouse ownership. Input that advances the clock to cutoff leaves the match finished with no new owner. The scene adds both players' catch statistics to the shared Results.

## V0.4 lifecycle and verification

`DuelScreen` extends SafeScreen, gates explicit Start and Resume on both app activity and focus, and guards delayed Results navigation after the game scene exits. Both games clear ownership when interrupted. Fishing's queued waiting and feedback time resumes from the saved active timestamp. A bite already open at interruption consumes one miss on Resume and starts normal feedback without awarding points or rerolling the opportunity. Settling deadlines as the game pauses remains silent.

Sumo's stress test exercises `SumoPhysics` and `SumoRules` directly using seeded collision, direction, boundary and interruption scenarios. Each scenario includes a reflected, player-swapped counterpart and checks pose symmetry to 0.035 units and velocity symmetry to 0.025 units/s. Collision steps are reported separately from scenario counts. Scene integration also moves both fighters through Godot's actual physics callback and drives Fishing through real viewport input with an injected clock. The replay and navigation tests validate scene lifetimes, resize connections, and preservation of global input accumulation.

The independent review added 360 seeded near-tangent approaches, covering expected contacts and misses around the full circle, with equal capped and unequal sub-cap speeds. This sweep compares both copies against a geometric contact expectation, checks total kinetic energy, and checks reflected and swapped poses. The original 1,200 scenarios also compare the credited player and double-exit outcome against an independent distance calculation.

## V0.5 local computer opponents

The registry advertises both modes for all six games. SceneRouter validates the mode and solo difficulty before creating a session, and uses the existing result guard and scene replacement on replay. Replay preserves difficulty. A completed Tic Tac Toe series keeps its session and alternating starter. Every scene creates its own CPU controller. `AiDifficulty` defines the options and `AiSchedule` owns a seeded random source and a single active-time deadline. The controllers have distinct input interfaces and no tree nodes, timers or deferred actions. LocalSettings stores the last selected difficulty alongside sound and vibration. New or invalid settings default to Easy.

Tap, Reaction and Fishing expose their clocks for deterministic tests. Tic Tac Toe advances its thinking delay only while its CPU turn is active. Air Hockey and Sumo count production solver steps. Focus and background conditions are tracked separately and new scenes inherit both conditions at entry. Existing games keep their explicit Resume or Restart Round flow. Air Hockey and Sumo refresh tactical input after pause and round transitions. Tap discards overshot backlog and emits at most one tap per update. When pausing, it advances the clock to the interruption and discards a CPU tap already overdue, keeping any deadline still ahead. Fishing freezes active time and invalidates an interrupted bite through the original rules. Solo input routes reject Player 2 touches, clicks and keys. Tic Tac Toe rejects all human board input during the CPU turn.

| Game | Easy | Normal | Hard |
| --- | --- | --- | --- |
| Tap Battle | 335–490 ms between taps | 170–245 ms | 112–142 ms |
| Reaction Battle | 700–1,300 ms | 350–650 ms | 180–320 ms |
| Tic Tac Toe | 25% immediate-win check, otherwise random legal cell | Immediate wins and blocks, 72% positional preference for centre or corners | Complete memoised Minimax, quicker wins and delayed losses, random optimal ties |
| Air Hockey | Decisions every 300 ms, 45% paddle speed, ±82 units of aim error, 18% skipped intercept decisions | 150 ms, 70%, ±38, 5%, linear interception | 75 ms, 95%, ±15, 0%, side-wall prediction and angled attacks |
| Sumo | Decisions every 31 steps, 55% joystick strength, ±0.44 rad, 38-unit edge margin | 16 steps, 80%, ±0.22 rad, 63-unit edge margin | 8 steps, 100%, ±0.085 rad, 74-unit edge margin and 120 ms motion forecast |
| Fishing | Cast 0.7–1.5 s, react 0.8–1.5 s, 15% early and 10% intentional miss | Cast 0.3–0.8 s, react 0.4–0.85 s, 7% early and 4% intentional miss | Cast 0.1–0.4 s, react 0.18–0.45 s, 2% early and 1% intentional miss |

Tic Tac Toe thinks for 350–750 ms at every level and submits its choice to the same rules that place a human mark. Reaction schedules a CPU timestamp only when the scene issues green. Before resolving a round or handling human input, the scene submits any CPU timestamp already due through the original reaction rules. That timestamp is set once independently of the human press. CPU false starts are disabled. Human reaction times measure engine input delivery from cue issuance, and CPU times are simulated delays. Display and touch sampling limit comparisons between them.

Air Hockey emits a full-radius legal paddle target through the existing solver. It defends, intercepts, attacks pucks in reach, or recovers from a poor position. At the top rail it moves into a legal lane and sweeps laterally when the puck sits above the nearest legal paddle centre. Hard's prediction approximates side-wall reflections and excludes uncertain future paddle and post contacts. Sumo emits a normalised joystick vector. It chases or pushes, repositions out of stalled contact, and takes the inward tangent around an oblique blocker near the shrinking ring. Both games preserve the V0.4 solvers and physics caps.

Fishing receives only the visible player state and public active match time. It schedules an early reel independently of any bite deadline, between 240 and 700 ms after observing WAIT. A normal reel is scheduled after observing BITE. The scene also reports the visible state immediately after a successful CPU action, so a long frame that skips a whole attempt cannot leave the controller waiting on an action it already used. Only starting a match draws a gameplay seed. The unchanged rules determine the opportunity, actual window, expiry and points. Tap, Reaction, Tic Tac Toe and Fishing submit the same validated scoring or action calls used by humans. CPU RNG draws never advance cue, opportunity or serve RNG streams.

The deterministic simulations run the controllers alongside the production rules or physics solvers. Results and methodology are recorded in the manual test plan. They measure benchmark performance on desktop. Difficulty feel and device responsiveness require play on hardware. [V0.5 validation](MANUAL_TEST_PLAN.md#v05-automated-and-desktop-validation)

## V0.6 Family Mode

The game registry advertises Family Mode alongside 1 Player and 2 Players. Setup selects either player and one of three assistance levels. More Help is the initial selection. A checkmark shows the selected player and level. Start validates both values and attaches a read-only `FamilyModeConfig` to the session. Replay shares the configuration with a fresh game scene. Tic Tac Toe keeps its series and alternates starters as before. Change Assistance opens setup with the results' configuration prefilled. SceneRouter validates that prefill before changing scenes. The app stores no assisted-player identity or assistance preference across separate sessions.

`SafeScreen.player_caption` renders an upright Computer identity for the solo opponent. Family Mode uses player-facing orientation and marks the assisted player's specific help with a star. Internal controller identifiers still use CPU where appropriate. Setup and Results explain the selected assistance and each game applies it through its existing actions, rules, or solver. Both players own their inputs.

| Game | A Little Help | More Help | Super Help |
| --- | --- | --- | --- |
| Tap Battle | 1.25× points | 1.50× | 2.00× |
| Reaction Battle | 150 ms allowance | 300 ms | 500 ms |
| Tic Tac Toe | Immediate win hint | Immediate win or block hint | Optimal Minimax move |
| Air Hockey | 110% paddle radius and acquisition radius, 95% defended goal opening | 120%, 90% | 130%, 80% |
| Sumo Battle | 110% mass, 105% acceleration | 120%, 110% | 135%, 115% |
| Fishing Battle | 1.25× reel window | 1.60× | 2.00× |

**Tap Battle.** Scores recompute from the full integer raw tap count and an integer percentage, rounded to the nearest whole point with halves rounded up. Display and results use that same value. Equal visible totals draw. Results show both raw counts and points.

**Reaction Battle.** Family Mode keeps the original callback timestamp and subtracts the selected allowance from a valid raw reaction, flooring at zero. The effective times tie within an inclusive 10 ms. While a response is pending, the latest competitive raw time for the other player is green time plus the first effective time, the draw threshold, and the other player's allowance. The pending window stays open through at least the first observed raw timestamp and is capped one microsecond before the existing five-second deadline. When both responses arrive the next update can resolve immediately. Early presses use the existing false-start rules and interruptions discard pending responses. The standard mode and solo deadline logic retain their original 10 ms raw-time window. Timing describes delivery to the engine rather than a physical display or touch latency measurement.

**Tic Tac Toe.** The move hint is a non-interactive star drawn into a legal empty cell on the assisted player's turn. Little Help finds immediate wins, More Help also finds immediate blocks, and Super Help reuses the existing Minimax search. Ties choose the lowest numbered cell in row-major order. A move or interruption refreshes or removes the hint. Players make each mark through the original board input and rule validation.

**Air Hockey.** One local `HockeyGeometry` belongs to the solver and is shared with input and rendering. It sets each paddle's radius, acquisition radius and legal movement bounds, and each end's posts and goal clearance. Goal assistance changes the opening between the inside post faces at the end the assisted player defends. The drawn pocket and goal checks use that same geometry. The swept solver still requires the whole puck to cross, keeps the speed caps and first-to-five rules, and resets at the original neutral centre and paddle positions. Standard geometry uses the existing dimensions. Family Mode keeps speed, inertia and restitution unchanged.

**Sumo Battle.** Fixed-step drive uses the assisted acceleration multiplier and the existing braking and maximum speed. Contact impulses divide by summed inverse mass, and penetration correction apportions movement inversely by mass about the centre of mass. If velocities need a common contact-normal component after speed limiting or a small sustained push, the mass-weighted component is capped to stay legal for both. Radii, restitution, time, shrink, ring-out criteria, and no-score double exits stay the same.

**Fishing Battle.** Only the bite window is multiplied using integer microseconds. The matching fish type, score, delay, and base window per attempt remain generated by the original paired seeding. The active match cutoff remains exclusive at 45 seconds. Resume still invalidates any interrupted bite and no assistance can award a catch on its own.

## V0.7 Tournament Mode

TournamentConfig captures cup length, gameplay mode and either Computer difficulty or existing Family Mode assistance. It draws 3, 5 or 6 registry entries that support the selected mode and have a playable PackedScene. Fisher–Yates uses an injected, dedicated random source. The preview can rerun the shuffle until Start. The active cup owns a validated copy of the configuration and ordered IDs.

TournamentManager owns one cup. It commits the next state before a scene opens. SceneRouter launches a regular GameSession and results page. The originating GameSession and its cup ID, slot, attempt and game ID must match the live match. The router also requires the originating game to be the current scene. Only final match callbacks can contribute. Fixed-target games also reject scores below their match threshold. A committed win earns 3 points and a draw earns 1 each. Totals are reconstructed from the ordered results. Every slot stays playable even after the lead is secured.

TournamentSave writes schema 1 JSON at `user://tournament.json`. The record holds the cup ID, configuration, ordered game IDs, status, next slot index, latest launch attempt, and one ordered result per completed slot. Each result holds the cup ID, slot, game ID, attempt, outcome and raw scores. The current GameSession is in memory. Persisted points, timers, input events, live AI state and physics poses are excluded. Writes use a flushed sibling temporary file and a same-directory rename. Loading validates the committed file, checks that the latest attempt matches the most recently committed result between games or at completion, and discards unknown fields from accepted result records. An unreadable save stays on disk until explicitly discarded. An interrupted temporary write may leave a temporary file. Loading uses the last committed primary file.

Normal focus and background notifications retain the live game scene and use its existing pause policy. Full relaunch after a launch commit restarts that slot, with a new attempt identity and the same deterministic gameplay and Computer seed streams. A committed result restores standings or the championship. If a result save fails, the result screen offers retry and blocks advancement or a direct return to the menu. When a background retry succeeds, the result screen refreshes on return. If the process ends before a successful result commit, the previous on-disk state remains the recovery point. The completed snapshot is retained for championship recovery and replaced atomically when the next cup starts. Confirmed abandonment removes the saved cup.

## V0.8A presentation layer

BattleUI owns the shared Theme, original card styling, typography, captions and scene-owned motion. MenuPage composes safe-area scrolling and the decorative geometry, while GameIcon and the two SVG illustrations provide lightweight artwork. Home, settings, setup, results and tournament flows reuse these components. Presentation effects change tint or opacity. The existing routes and tournament save operations execute independently of those effects.

The Reduced Motion preference is stored in `user://settings.json` alongside the existing local feedback settings. Older files default Reduced Motion to off. [Design system](DESIGN_SYSTEM.md) · [Asset inventory](ASSET_INVENTORY.md)

## V0.8B gameplay feedback

GameplayFX owns a fixed pool of twelve accents per surface and at most one score pop. Pool slots are reused and the frame callback sleeps when idle. Rendering effects consume accepted actions and published solver outcomes. They ignore input, clear on pause and focus loss, and are freed with their scene. Reduced Motion replaces gameplay accents with stationary acknowledgement and skips board motion, ambient pond motion and confetti.

AudioManager generates short mono PCM cues at startup and uses one playback voice. Tap audio and shared collision audio have separate playback caps. These checks happen after gameplay decisions. Audio stops on focus loss, suspension, leaving a match, and disabling sound. Selective haptics use Godot’s handheld API and the existing preference.

Reaction Battle calls its usual rule advance before updating its accessible TAP label and traffic-light drawing state. The green lamp is solid from the first eligible draw. It has no start sound. The green callback timestamp and input timestamps are application measurements. Display refresh, compositor latency, and touch delivery can each affect the interval a player experiences. The displayed precision represents timestamp formatting. It does not establish measured hardware latency. Fishing uses its authoritative bite state for the immediate action label and bobber signal. Fish-specific presentation is gated on a successful catch.

The results scene waits for tournament persistence to succeed before playing result feedback. SceneRouter and TournamentManager still own navigation and result commits. Visual effects can finish or be cancelled without changing either operation.

## V0.8C shipping resources and HUD updates

Fishing keeps its normal match advance and Computer callbacks. It refreshes its HUD when the visible second, match phase or fisher state changes, and immediately after accepted player and Computer actions. Sumo updates the HUD when the displayed second, phase or Computer tactic changes. It redraws joysticks on input and state transitions. The production physics loops and rule clocks use their existing paths.

The iOS preset uses a pack filter for development fixtures and keeps the native icon and high-resolution storyboard images outside the shipping PCK. Godot still imports the runtime scene sources and the lightweight launch PNG. The local preset remains ignored and uses the existing signing configuration. Both exported packs boot and route to all six games. [iOS guide](IOS_BUILD_GUIDE.md#v08-ios-export)

## V0.8 independent review

Dynamic button captions update the visible text and accessible name together. Result-save failures share the existing tournament modal guard, so rapid retries cannot stack dialogs or detach focus from the retry action. The dialog surface is opaque while its content animates. Backgrounding and focus loss settle the completed Tic Tac Toe board and cancel celebration callbacks waiting on layout. These changes leave gameplay outcomes and tournament save order intact.

## V0.9A monetisation

`GameRegistry` still describes the six implemented games and their supported modes. `AccessPolicy` applies commercial rules to stable game IDs, modes and cup types. `PurchaseManager` supplies the current entitlement and builds eligible pools for the existing seeded tournament shuffle. `SceneRouter` checks navigation, launch and replay. `TournamentManager` validates entitlement before saving a new tournament or issuing a launch attempt. [Full access policy](MONETISATION.md)

Tournament decoding still validates the entire save against the registry. It preserves content currently locked by entitlement. A separate access decision routes an unfinished protected cup to saved standings with restore and abandonment actions. An already issued match attempt can submit its result once using the same identity and save rules. Access is checked again before the next launch.

The configured provider owns commercial signals. Verified ownership is distinct from product information, operation request IDs and pending approval. The no-store provider grants no premium access. The development provider lives under excluded test resources and its injection and command-line loading both require a debug runtime. The scene-owned purchase panel shares theme, safe area and accessibility controls. Its temporary gate state is bound to that panel and is cleared on dismissal, focus loss and backgrounding.

## V0.9B and V0.9C native StoreKit

The iOS provider is a GDScript adapter backed by a static GDExtension. The C binding registers a narrow command and event interface. A Swift MainActor service validates StoreKit transactions and runs one update listener plus an unfinished recovery task. The purchase manager polls the in-memory queue independently of scene lifetime. It applies an entitlement before giving Swift the acknowledgement for StoreKit finish. Swift invalidates stale entitlement snapshots and verifies bundle, product, type and environment. Only Debug accepts verified Xcode-local transactions. [Native integration](STOREKIT_INTEGRATION.md)

The V0.9 stable checkpoint records user-confirmed access after a fully offline cold launch on a physical device following an Apple Sandbox purchase. This confirms the reported StoreKit entitlement reuse on that device. Reinstallation, cross-device restore, and Apple Account isolation have separate acceptance scenarios. The Home card order belongs to the Home scene. Tournament pools continue to use registry order, and saved cups retain their existing sequence and format. [V0.9 checkpoint](MANUAL_TEST_PLAN.md#v09-stable-release-checkpoint)

## V1.0 release configuration

V1.0 preserves the V0.9 save schema, StoreKit bridge and access boundaries. The iOS exporter separates the marketing version in Godot from the Xcode build number and omits empty template permission strings for unused protected resources. [Candidate report](RELEASE_CANDIDATE_REPORT.md)
