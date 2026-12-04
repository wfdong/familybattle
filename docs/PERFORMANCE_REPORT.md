# Family Battle V0.8 performance and size report

V0.8.0 passed the stable checkpoint with user-reported physical iPhone and iPad acceptance. The measurements below describe desktop execution and unsigned builds. [Acceptance record](MANUAL_TEST_PLAN.md#v08-stable-release-acceptance)

## Desktop measurements

Apple M3, arm64, macOS 26.6.2 (25G83), Godot 4.7.2 stable official (ed1daf0bf), Compatibility renderer, 768 × 1024 desktop window. The development executable and production game scenes were used. Each sample started a fresh Godot process with warmed resource imports and normal OS file caching. We alternated three V0.8B and three V0.8C samples on the same host after Xcode compilation finished.

Startup is process launch to the first rendered Home frame, measured by the harness. Transitions run from the route call to the first rendered destination frame. Gameplay figures use 180 consecutive post-draw frame intervals after a 12-frame warm-up, with active physics in Hockey and Sumo and an ongoing Fishing cast. CPU time and maximum RSS are for the entire probe process, including startup and the three game scenes. Sound was disabled for both versions to keep the workload repeatable.

| Desktop observation | V0.8B median | V0.8C median |
| --- | ---: | ---: |
| Process start to first Home draw | 663.81 ms | 670.61 ms |
| Home to Hockey mode selection | 65.38 ms | 58.34 ms |
| Hockey mode selection to game | 41.33 ms | 41.17 ms |
| Home to Sumo mode selection | 14.55 ms | 12.60 ms |
| Sumo mode selection to game | 33.28 ms | 40.17 ms |
| Home to Fishing mode selection | 15.29 ms | 13.76 ms |
| Fishing mode selection to game | 23.73 ms | 26.76 ms |
| Hockey frame interval, p50 / p95 | 8.39 / 13.39 ms | 8.36 / 13.13 ms |
| Sumo frame interval, p50 / p95 | 8.37 / 12.28 ms | 8.39 / 13.21 ms |
| Fishing frame interval, p50 / p95 | 8.35 / 13.41 ms | 8.53 / 13.33 ms |
| Whole-run CPU time / occupancy | 1.43 s / 24.9% of one core | 1.45 s / 25.2% of one core |
| Maximum process RSS | 255,639,552 bytes | 257,523,712 bytes |

Startup samples ranged from 663 to 1,159 ms before and 662 to 678 ms after. The before run includes one slower first launch. Display-paced frame intervals and draw calls were broadly similar. The sample does not establish a runtime speedup. Three local samples do not characterize sustained mobile frame rate, power or memory pressure.

Reproduce each sample from the repository root with `python3 family-battle/tests/visual/run_performance_probe.py family-battle`. The probe files are development fixtures and are excluded from both export packs.

## iOS build size

Xcode 26.6 (17F113) built generic iOS arm64 Debug and Release products with signing disabled, using the corresponding Godot 4.7.2 templates. The baseline is the V0.8B tree at project version 0.7.0. V0.8C uses 0.8.0. Values are logical bytes. Bundle and archive sizes sum regular files and exclude symlinks.

| Artifact | Before | After |
| --- | ---: | ---: |
| Project `assets/` directory, excluding import sidecars | 14,331 | 51,361 |
| Native-export-only source art, excluding import sidecars | 0 | 250,871 |
| Godot PCK, Debug and Release | 561,464 | 389,340 |
| Unsigned Debug `.app` | 104,088,383 | 104,010,506 |
| Unsigned Release `.app` | 87,824,703 | 87,746,866 |
| Unsigned Release executable | 86,080,864 | 86,080,896 |
| Native compiled asset catalog | 1,148,472 | 1,225,208 |
| Xcode-generated 1024-pixel icon PNG | 272,820 | 198,978 |
| Unsigned Release `.xcarchive` | — | 87,418,213 |

The pack is 172,124 bytes smaller, about 30.7%. The stock engine dominates bundle size. The unsigned archive is a local build artifact. A signed device installation footprint, signed distribution IPA and App Store download size were not measured.

## Audit and changes

- The V0.8B iOS PCK contained the test runner, integration fixtures and capture tools. The documentation and screenshots were already outside the Godot project. The local iOS preset excludes `tests/*,scripts/*,export_assets/*` from the pack. Debug and Release PCKs booted and opened all six game scenes. The excluded master icon and 3× launch image were present in native Xcode resources.
- Fishing was formatting two player displays and refreshing controls on every sync. It now refreshes the HUD when the visible second, player state or match phase changes, plus immediately on accepted actions. The Computer deadlines, fishing opportunity sequence and exact cutoff are unchanged.
- Sumo was formatting the HUD on every fixed step and redrawing both joysticks each physics frame. HUD refresh now follows visible changes. Joystick redraw follows input and state transitions. The rule clock and solver are unchanged.
- Reviewed Tap, Reaction, Tic Tac Toe and Hockey draw and callback paths. The short-lived effect pools are bounded and freed with their scenes. Audio uses one playback voice and precomputed tones. No evidence justified changing solvers, timing, AI or the engine build.
- Removed the unused root Godot placeholder. The original mascot icon master is opaque sRGB. The native and engine splash use the same cream and mascot art, with no artificial display delay.

## Export and device validation

Both exported PCKs booted and navigated all six production scenes. The unsigned Debug and Release app plists declare 0.8.0, portrait iPhone and iPad, and iOS 15.0. The existing bundle identifier and Team selection were preserved. Xcode’s generated 1024-pixel asset is byte-identical to the project master. Build and archive products stayed outside Git, and signing and distribution were outside this checkpoint.

Run cold launches, live games, memory and energy measurements, icon inspection, and upgrade-in-place save checks on both physical form factors. [iOS build procedure](IOS_BUILD_GUIDE.md#v08-ios-export) · [Physical acceptance](MANUAL_TEST_PLAN.md#v08c-ios-acceptance)

## Independent V0.8 review build

Fresh Godot 4.7.2 exports passed the runtime pack probe for all six game scenes. The production packs excluded test, tooling and native-only art paths. Both packs were **389,900 bytes** after the review fixes. Xcode 26.6 built an unsigned Debug bundle of **104,011,098 bytes** and an unsigned Release bundle of **87,747,450 bytes**. Both generated plists declare version 0.8.0, iPhone and iPad, and portrait. The bundle identifier, Team ID and signing style match the implementation builds. The generated 1024-pixel AppIcon PNG is still byte-identical to the opaque sRGB master.

Three fresh development-executable samples used the same 768 × 1024 Apple M3 workload. The median first Home draw was 646.12 ms. Hockey p50/p95 frame intervals were 8.41/13.21 ms, Sumo 8.36/13.36 ms and Fishing 8.38/13.49 ms. Whole-process median CPU occupancy was 25.3% of one core and peak RSS was 256,704,512 bytes. These results are in the same range as V0.8C’s desktop samples. They do not establish a sustained mobile frame rate, latency or power budget.
