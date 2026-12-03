# Changelog

## 0.1.0

### Stable checkpoint · 3 December 2026

- Recorded user-reported installation and testing on physical iPhone and iPad. The iPad installed successfully after freeing device storage. Individual device test results remain unrecorded.
- Documented the iOS build configuration and kept generated exports, caches, and local signing material out of Git.

### Release review fixes

- Count elapsed round time up to a pause or focus-loss notification and freeze the clock until Resume.
- Reject overlapping scene changes and replay without a result. Discard deferred results from an exited game and avoid duplicate safe-area updates on resume.
- Verify settings writes before replacing the saved file so a failed or truncated write preserves the last valid settings.
- Expanded regression coverage for touch reuse and cancellation, scene cleanup, navigation, timing boundaries and settings recovery.

### Initial implementation

- Added Tap Battle for two players on one device with a three-second countdown, ten-second round, pause and resume, results and replay.
- Added a responsive game menu, original geometric artwork and coming-soon entries for Air Hockey, Tic Tac Toe, Reaction Battle, Sumo Battle and Fishing Battle.
- Added independent touch routing, desktop mouse and A/L input, safe-area layout and rotated Player 2 gameplay labels.
- Added on-device feedback settings, generated sound cues and a supported-device vibration cue.
- Added deterministic headless tests and platform-specific manual checks.
