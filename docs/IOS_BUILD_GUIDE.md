# iPhone and iPad build guide

## V0.1 build configuration

Configuration recorded at the 3 December 2026 checkpoint from the Godot project, the local iOS preset, and the generated Xcode project.

| Item | Configuration |
| --- | --- |
| Application version | `0.1.0` in Godot and the generated Xcode marketing and build versions |
| Engine | Godot `4.7.2.stable.official.ed1daf0bf` with matching export templates |
| Build tools | Xcode 26.6 (`17F113`) on Apple silicon macOS |
| Rendering and layout | 2D Compatibility renderer, portrait, 720 × 1280 reference viewport |
| Device target | iPhone and iPad, arm64, iOS/iPadOS deployment target 15.0 |
| Local Xcode configuration | Project-only export, Debug run scheme, automatic signing |

## V0.2 export

At the V0.2 checkpoint the Godot project and generated local Xcode marketing and build versions were `0.2.0`. The renderer and target layout follow the V0.1 configuration above. For a fresh export, verify that the Xcode target shows `0.2.0` before building.

## V0.3 export

At the V0.3 checkpoint the Godot and generated Xcode marketing and build versions were `0.3.0`.

## V0.4 export

Export a fresh Xcode project from Godot 4.7.2 using the iOS preset. Its blank version overrides inherit `0.4.0` from `project.godot`. In Xcode, verify the target’s marketing and build versions before installing. The iPhone and iPad targets and renderer follow the configuration above. Keep local Xcode exports and signing material outside tracked files. [V0.4 acceptance plan](MANUAL_TEST_PLAN.md#v04-iphone-and-ipad-acceptance)

At the V0.4 checkpoint, the local export's Debug and Release configurations both used `0.4.0` for the marketing and build versions.

## V0.5 export

For V0.5 acceptance, export a fresh Xcode project. The local iOS preset can inherit `0.5.0` from `project.godot`. Verify the generated marketing and build versions with Xcode before installing the Debug build. [V0.5 device procedures](MANUAL_TEST_PLAN.md#v05-iphone-and-ipad-acceptance)

At the V0.5 checkpoint, Debug and Release in the local export both used `0.5.0` for the marketing and build versions.

## V0.6 export

Export the 0.6.0 project with Godot 4.7.2 and matching iOS templates. The local iOS preset can inherit the version from `project.godot`. Verify the Xcode marketing and build versions and install the Debug build on both physical devices. [V0.6 physical regression checklist](MANUAL_TEST_PLAN.md#v06-physical-regression-checklist)

At the V0.6 checkpoint, the local export used `0.6.0` for the marketing and build versions in both Debug and Release.

## Export and run

1. Open `family-battle/project.godot` on macOS. In Godot's export-template manager, install the templates matching the installed editor version.
2. Open **Project → Export** and add the **iOS** preset. Set the target to iPhone and iPad, the minimum OS to 15.0, and enable project-only export. Enter the Apple Team ID and a unique bundle identifier for your signing team. [Godot iOS export guide](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html)
3. Export to a dedicated folder such as `family-battle/build/ios/`. Open the generated `.xcodeproj` in Xcode.
4. In **Signing & Capabilities**, select the development team. Choose the connected iPhone or iPad and run the Debug scheme. See the [manual test plan](MANUAL_TEST_PLAN.md) for device cases.

The local export preset, generated Xcode project and build output are ignored by Git. Keep signing certificates, provisioning profiles and credentials on the build machine. The tracked `build/.gdignore` keeps generated assets out of Godot's resource import.

## iPad installation and free storage

The user reported that the first iPad installation failed because the device had insufficient free storage. Installation succeeded after storage was freed. No app defect was confirmed for this incident.

If installation fails with a storage error, open **Settings → General → iPad Storage**, free space on the device, and retry the install from Xcode. The same storage screen is available on iPhone under **iPhone Storage**. [Apple device storage guide](https://support.apple.com/en-gb/108429)

## Device verification record

The user reported successful V0.1 installation and testing on physical iPhone and iPad.

For V0.2, the user confirmed physical iPhone and iPad validation and all 31 manual acceptance checks passed. [V0.2 acceptance record](MANUAL_TEST_PLAN.md#v02-acceptance-record)

For V0.3, the user confirmed physical iPhone and iPad validation and all 42 manual acceptance checks passed. App Store distribution and Android deployment remain unverified. [V0.3 acceptance record](MANUAL_TEST_PLAN.md#v03-acceptance-record)

For V0.4, the user reported passing all 55 items on the user-facing manual checklist across physical iPhone and iPad testing. [V0.4 acceptance record](MANUAL_TEST_PLAN.md#v04-acceptance-record)

For V0.5, the user reported successful overall physical iPhone and iPad validation. The individual Fishing Battle computer cutoff check was still open at that checkpoint. [V0.5 acceptance record](MANUAL_TEST_PLAN.md#v05-release-acceptance-record)

For V0.6, the user reported that all manual acceptance checks passed on physical iPhone and iPad, including the Fishing Battle computer cutoff. [V0.6 acceptance record](MANUAL_TEST_PLAN.md#v06-release-acceptance-record)

## V0.7 device build

Export with the matching Godot 4.7.2 iOS templates. Verify marketing version and build version show `0.7.0` in the newly generated Xcode target. The preset inherits the project version. When testing relaunch recovery, stop and reopen the installed app without deleting it or clearing its local data. [V0.7 device acceptance](MANUAL_TEST_PLAN.md#v07-iphone-and-ipad-acceptance)

At the V0.7 checkpoint, the current local Xcode export used `0.7.0` for both marketing and build versions in Debug and Release. The user reported all 58 manual checks passed on physical iPhone and iPad. [V0.7 acceptance record](MANUAL_TEST_PLAN.md#v07-release-acceptance-record)
