# Family Battle design system

## V0.8A visual audit

The V0.7 home screen uses one coral surface for all six game cards. The small icons do most of the recognition work, while repeating “Play” adds little. The logo, title, tagline and menu are vertically centred as separate blocks, creating a long quiet area above the most important actions on taller screens.

Mode and difficulty screens place descriptions in separate rows below their buttons. On a narrow screen that makes it harder to tell which description belongs to which choice, and Family setup puts the game-specific preview below several similarly weighted rows. Tournament standings and championship results use similar text styles for actions, match records and headings. The game-result headings, high-contrast outlines, explicit player names, checkmarks and safe-area settings provide a good accessibility baseline.

The rework centres the visual identity around the mascot pair and assigns each game a recognisable illustration and tint. Headings, choices, scores and actions get a clearer size and surface hierarchy. Scrollable pages start at the same vertical inset, with the primary route and focus order preserved. The production gallery captures the same twelve views across both versions. [Before](screenshots/v0.8a/before/) · [After](screenshots/v0.8a/after/)

## Foundations

| Token | Use |
| --- | --- |
| Cream `#FFF6E8` and paper `#FFFDFA` | Page background and quiet surfaces |
| Midnight `#29364E` and muted `#545D70` | Primary text, labels and action copy |
| Coral `#F27D68` and blue `#579FE8` | Player identities, paired with labels and marks |
| Gold `#F4C75D`, green `#83BD81`, lavender `#B6A0D8` and aqua `#76C6C0` | Cups, game artwork, selection feedback and progress |

BattleUI owns shared Godot Theme styles, spacing, typography, corner radii, depth and focus treatments. It uses the engine’s fallback font with an emboldened FontVariation for headings and button labels. Body copy is 25 design units, small supporting copy 21, and screen titles 56. Heading weight and size establish hierarchy. Text remains live and can wrap. No font files are bundled by the project.

Layouts target the existing 720 × 1280 portrait design space. MenuPage centres up to 650 units of content horizontally with a 24-unit gutter and uses the shared safe-area scroll view. Home can expand to 920 units. It uses two columns on narrow layouts and switches to three once the content reaches 820 units. Standard button targets are 88 design units high. Pressed, disabled and focus treatments are defined in the Theme. Selection is communicated through explicit checkmarks and labels as well as colour. Decorative layers ignore pointer input.

## Motion and navigation

Press accents last 100 ms, section selection transitions 150 ms, and page and dialog entrances 210 ms. The node that owns a visual effect also owns its tween. A new effect replaces the previous one. Opacity and tint changes leave hit targets and focus order intact. SceneRouter continues to handle navigation immediately and retains its duplicate-action and tournament save guards. No visual tween owns a route or persistence callback.

Reduced Motion is a boolean in the existing local settings. Missing or invalid values default to off. When on, presentation tweens are skipped and controls retain immediate pressed and selected states. Gameplay timing, physics and feedback use their existing code paths.

## Artwork and components

The home wordmark uses the shared display font with live text beside the original coral and blue mascots. Card surfaces use restrained shadows and highlights. GameIcon owns the six recognisable silhouettes and tints, as well as mode and difficulty symbols. The trophy appears on tournament entry, setup and championship screens. Results use the mascots or the completed Tic Tac Toe board. [Asset inventory](ASSET_INVENTORY.md)

## Gameplay presentation

Use motion to acknowledge a valid action, make score changes easier to follow, or show a completed match. Keep timing-critical cues solid and immediate. Reaction uses one shared traffic light with distinct lamp shapes and WAIT, READY, and TAP text. Fishing combines a clear text cue with a high-contrast bobber ring. Standard and assisted arena drawings use the same geometry as the respective solver.

Tap accents flank the score. Tic Tac Toe marks stay at their cell centres and the result line grows over the winning cells. Air Hockey highlights contact and goal pockets without changing the puck silhouette. Sumo shows the active boundary and the shrink warning together. Fishing shows distinct catch art only after the game grants a catch. The board remains immediately playable after its existing explicit mode or difficulty launch. [V0.8B device checks](MANUAL_TEST_PLAN.md#v08b-gameplay-presentation)

## V0.8 app icon and launch

The mask-ready square app icon places the two mascots in a cream playing field on midnight navy. The source keeps a square fill to all four corners. iOS applies the home-screen mask. The PNG master is opaque 1024 × 1024 in sRGB. Launch uses the mascot pair on the same cream as the home screen, with no minimum display delay. [Editable icon source](../family-battle/assets/icons/family_battle.svg) · [iOS master](../family-battle/export_assets/app_icon_1024.png)
