# Product requirements

## Current commercial model · V0.9A

- Tap Battle, Air Hockey, Tic Tac Toe and Fishing Battle are permanently free and unlimited. Every accessible game includes 1 Player with Easy, Normal and Hard, same-device 2 Players, and Family Mode with either player and all three assistance levels.
- The free Quick Cup has three distinct games from the four free titles. Every mode and local progress recovery is available. Full Game adds Reaction Battle and Sumo Battle in every mode, Family Cup with five distinct games, Grand Cup with all six, and all six titles in the Quick Cup pool.
- Full Game is one permanent non-consumable subject to verified store revocation. The Australian price target is AUD 2.99. Use the provider’s localized current price. Gameplay and cup saves remain offline. There are no play limits, ads, subscriptions, consumables, accounts or compulsory purchase prompts.
- Show an accessible grown-up gate only in response to a commercial entry. Keep the paywall dismissible and preserve saved cups across entitlement changes. Apply confirmed revocation at the next navigation boundary once an active match can finish.
- The sections below record the requirements of earlier milestones. [Monetisation policy](MONETISATION.md)

## V0.1

Family Battle gives two people on the same device a short, offline game they can start and replay without setup. The default experience is portrait on an iPhone or iPad, with an Android-compatible project design.

- The main menu shows the game lineup and Settings. Tap Battle opens Local Two-Player mode. Air Hockey, Tic Tac Toe, Reaction Battle, Sumo Battle and Fishing Battle are visible and disabled.
- Start begins a three-second countdown. For the next ten seconds of active time, award one point per valid new press, with up to one scoring contact per player at a time. The two players can score independently and simultaneously.
- Player 1 plays on the bottom coral zone. Player 2 plays on the top sky-blue zone with labels facing the opposite direction. Neither holding nor dragging awards extra points. Countdown, pause and finished states ignore scoring.
- Pause on interruption and wait for explicit Resume. The countdown and round timer stay frozen while paused.
- Display the unadjusted scores and declare the higher scorer the winner or announce a draw. Provide Play Again and Main Menu.
- Persist Sound and Vibration settings locally. Gameplay works offline without accounts, telemetry, ads or external runtime services.

## V0.2

- Tap Battle, Reaction Battle and Tic Tac Toe are playable in offline local two-player mode. Air Hockey, Sumo Battle and Fishing Battle remain disabled.
- Reaction Battle uses red WAIT for 0.5 seconds, then yellow READY for a random 1.0–4.5 seconds before green TAP. A valid first press scores, an early press gives the opponent a point, and presses within 10 ms of each other draw when both are early or both follow green. A five-second no-response timeout adds no points. Each round resolves once and the match ends at three points. An interruption discards that round and keeps previously earned points.
- Tic Tac Toe uses a shared square 3 × 3 board with alternating turns. A fresh gesture selects an empty cell. A winning line takes precedence over a draw on the full board. Play Again alternates the starter and keeps current-session wins and draws. Reset Match and the main menu discard those counters. Backgrounding preserves the board and turn and discards the pending gesture.

## V0.3

- Air Hockey joins Tap Battle, Reaction Battle and Tic Tac Toe in offline local two-player mode. Sumo Battle and Fishing Battle remain disabled.
- Two players drag their own paddles. Each paddle stays fully within its half. The first to five full-puck goals wins. A new match begins with an explicit Start and a mirrored coin-toss serve. Later serves alternate.
- Pause and backgrounding preserve the rink state and clear drags. Live play resumes after a countdown. A stuck puck resets to a neutral serve with no change in scores.

## V0.4

- All six games are available in offline local two-player mode. Other modes remain unavailable.
- Sumo Battle gives each player a joystick and an identical circular fighter. Players can move anywhere in the ring. A centre strictly beyond the shared boundary gives the other player one round win. A same-step double exit or a 30-second timeout draws the round. The ring shrinks smoothly from 10 to 30 active seconds. First to three wins takes the match.
- Fishing Battle gives each player a separate pond and a shared 45-second match clock. Cast, wait for the bite cue and make a fresh press while the window is open. Each player's nth attempt has the same fish, wait and window. The highest total wins and equal scores draw. Results include both catch counts and best catches.
- Both games require explicit Start and explicit Resume. Backgrounding or focus loss freezes play and clears controls. Fishing preserves waiting and feedback and consumes an interrupted bite as a miss on Resume.

## V0.5

- All six games support offline Single Player at Easy, Normal and Hard alongside Local Two-Player. The human uses Player 1 controls and Player 2 is the CPU.
- Solo mode shows an upright CPU and difficulty label and rejects human controls for Player 2. Human and computer use the same validated scores, turns and movement.
- All difficulty levels are available from the start. Easy is the default and the last selection is remembered locally. Play Again keeps mode and difficulty. Tic Tac Toe also keeps series counters and alternates the starter.
- Solo results identify a human win, CPU win or draw and provide a route to the game's mode choices. CPU decisions stop on interruptions and follow the game's existing resume or restart policy.

## V0.6

- All six games offer 1 Player, 2 Players, and Family Mode. The local opponent is called Computer in single-player UI and accessibility descriptions.
- Family Mode requires the players to choose who receives assistance and confirm it with Start. Three levels preview the actual game-specific effect and a star identifies the assisted player during play and results.
- Assistance stays fixed during the match. Both humans keep control of their actions. Replay preserves help, and Change Assistance returns to the setup. A new standard game starts with standard rules.
- The game remains offline and the selection stores no personal profiles or age information.

## V0.7

- Offer offline Quick, Family, and Grand Cups using 3, 5, or 6 unique eligible games. Preview and reshuffle the complete order before Start. Use one fixed difficulty or Family assistance configuration per cup.
- Award 3 tournament points per match win and 1 per player for a draw. Require an explicit next-game action. Equal final scores give Joint Champions in local player modes or a Tournament Draw in solo mode.
- Save completed results locally, restart an interrupted match after relaunch, and support confirmed abandonment. Championship replay starts a fresh cup with the same configuration and order.
