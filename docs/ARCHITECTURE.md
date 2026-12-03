# Architecture

The repository keeps the existing `family-battle/` Godot project in place. Project instructions, release notes and design documentation are at the repository root. Paths below are relative to `family-battle/`.

| Area | Responsibility |
| --- | --- |
| `core/` | Registry metadata, supported modes, session and result data, settings storage |
| `core/input/touch_router.gd` | Touch origin, contact ownership and desktop input translation |
| `autoload/` | In-memory app state, validated scene changes, settings and feedback |
| `scenes/` | Main menu, mode selection, settings, results and shared layouts |
| `games/tap_battle/` | Tap Battle scene, round presentation and pure round rules |
| `assets/` | App icon and the shared Godot theme. Other game icons and tones are generated in code. |
| `tests/`, `scripts/` | Headless checks and the executable test entry point |

## Navigation

The registry defines each game's ID, name, description, availability, scene path and supported modes. The main menu derives its cards from the registry. SceneRouter validates selections before changing scenes and rejects new requests while a scene change is pending. AppState carries the selection, active session and result across screen transitions. Replay requires a completed result and uses the same start route to create a fresh game scene and rule state.

## Input and timing

Tap Battle passes viewport-space player rectangles and input events to TouchRouter. The router records the origin for each contact, including ignored presses. Only a scoring press claims one of the two player slots. A second finger, a contact started before play, or a contact started in the shared control area cannot score until released and pressed anew. A drag leaves the original ownership intact. A release or cancellation frees only the matching slot, and pause or scene exit clears the full router. Touch-to-mouse emulation serves Godot menus and controls. The gameplay router filters events marked as emulated.

The scene advances TapBattleRules with elapsed time from a monotonic clock, including before scoring an input event. The rules consume three seconds of countdown, then ten seconds of play, including any elapsed time that crosses the countdown boundary. Pause accounts for elapsed time up to the interruption notification, then stops the clock and invalidates input ownership. Resume starts a new clock interval without changing the remaining duration. The finished game schedules results while it owns the current scene.

## Layout and feedback

SafeScreen uses Godot's physical display safe area on mobile, converting it to viewport coordinates before applying content insets. The background extends edge to edge. Menu pages use a width limit and scroll as needed. The game menu uses two or three columns based on available width. In gameplay, a wrapper preserves the rotation of Player 2’s labels while the central controls stay upright. [Godot viewport transforms](https://docs.godotengine.org/en/stable/tutorials/2d/2d_transforms.html), [Godot display safe area](https://docs.godotengine.org/en/4.7/classes/class_displayserver.html#class-displayserver-method-get-display-safe-area)

SettingsManager loads `user://settings.json`. Booleans default to enabled if absent or invalid. Writes use a sibling temporary file. The save code closes and reads back the temporary file before replacing the saved file, so a short write leaves the previous file intact. Save errors are shown in Settings. AudioManager synthesizes WAV cues in memory and requests one end-of-round vibration on mobile when enabled. Android builds need the export preset’s VIBRATE permission for the pulse. Device hardware and OS settings determine whether the request produces feedback. [Godot vibration API](https://docs.godotengine.org/en/4.7/classes/class_input.html#class-input-method-vibrate-handheld)

## Add a mini-game

1. Add a typed rules model and a scene under `games/<game_id>/`. Keep timers and score logic testable by passing in elapsed time and player actions.
2. Extend SafeScreen for layout and reuse TouchRouter for region-based press scoring. If the game needs drag motion, use the existing contact origin to apply drag actions to the original player.
3. Set the registry entry’s implemented modes, availability and scene path together. Add any new supported mode to mode selection when it has a working game scene.
4. Finish the round by handing a GameResult to SceneRouter. Ensure the result supports the mini-game’s result presentation and that replay starts without leftover state.
5. Cover rules, input cleanup, focus interruptions and the scene flow. Check the actual controls and safe areas on both phone and tablet.
