# Merry Blasters

An original holiday retro space shooter. One HTML file (`web/index.html`) is the whole game:
pixel art, font and sound are all drawn or synthesized in code, so it runs offline.

## Play
- **Browser (any device):** open `web/index.html` in Chrome or Safari.
- **Mac app:** `mac/Merry Blasters-mac-arm64.zip` (Apple Silicon) or `-x64.zip` (Intel).
  It is ad-hoc signed, not notarized: the first time, right-click the app > Open, or allow it in
  System Settings > Privacy & Security > Open Anyway.
- **Android:** build the APK (below) and install it on the phone.

## Controls
- Keyboard: arrows or A/D move, Space/Z fires, P or Esc pauses, M toggles sound, Enter starts.
- Gamepad: stick or d-pad moves, A/B/X/Y or RB/RT fires, Start pauses.
- Touch or mouse: drag to fly, keep a finger down to fire, tap the II at the top right to pause.

## Modes
- **Little Elf:** slow enemies, nobody shoots back, auto-fire, no game over.
- **Sleigh Pilot:** the classic game.
- **Santa's Ace:** faster dives and more coal.

## Build
- **Android:** `android/` is a plain WebView app (Java, no extra libraries). Copy `web/index.html` to
  `android/app/src/main/assets/`, then open `android/` in Android Studio and press Run, or run
  `./gradlew assembleDebug` with the Android SDK installed. `.github/workflows/android.yml` does the
  same on GitHub Actions and uploads the APK.
- **Mac:** `mac/app/` is an Electron wrapper. `npm i -D electron@33 @electron/packager@18`, copy
  `web/index.html` into `mac/app/`, then
  `npx electron-packager mac/app "Merry Blasters" --platform=darwin --arch=arm64 --icon=mac/icon.icns`.

## Phones

On phones the playfield stretches to fill the screen's height. On the title screen, tap
**Tilt to steer** to fly the sleigh by tilting the phone left and right (keep a finger down to
fire). The way you hold the phone when a game starts counts as level. The setting is remembered.

## Gift intro

The game opens on a wrapped present with a gift tag from The Clark 5. Add `?to=Name` to the web
link (for example `index.html?to=Grandma`) to put that person's name on the tag.

## iPhone and iPad

`ios/` wraps the game in a small Swift app (project made by XcodeGen from `ios/project.yml`).
Every push runs an unsigned check build. Release builds attach a signed
`MerryBlasters-<version>-ios.ipa` once these repository secrets exist
(Settings > Secrets and variables > Actions):

| Secret | What it is |
| --- | --- |
| `IOS_TEAM_ID` | Your Apple Developer Team ID |
| `IOS_CERT_P12_BASE64` | Apple Distribution certificate exported as .p12, then base64 |
| `IOS_CERT_PASSWORD` | The password you gave that .p12 |
| `IOS_PROFILE_BASE64` | Provisioning profile for `ai.gestura.merryblasters`, base64 |

Make the base64 values on a Mac with `base64 -i file.p12 | pbcopy`.

The repository variable `IOS_EXPORT_METHOD` picks how it is signed: `release-testing` (Ad Hoc, the
default; installs only on iPhones registered in your developer account) or `app-store-connect`
(for TestFlight or the App Store; the profile has to be the matching kind).

## Versions and releases

The version lives in the `VERSION` file and shows at the bottom of the title screen.
Android, Mac and Windows builds all use it.

To put out a new release:

```
scripts/set-version.sh 1.0.1
git commit -am "Version 1.0.1"
git tag v1.0.1
git push origin main v1.0.1
```

On a phone you can skip git: after the version change is on main, open the repo's Releases page, choose
**Draft a new release**, type the tag (like `v1.0.1`) and publish. Either way, the tag runs the **Release** workflow, which builds and attaches:

- `MerryBlasters-<version>-android.apk` (signed with the family key in `android/app`, so each APK installs over the last one)
- `MerryBlasters-<version>-mac-arm64.zip` (Apple Silicon) and `-mac-x64.zip` (Intel), ad-hoc signed
- `MerryBlasters-<version>-windows-x64.zip` (unzip and run `Merry Blasters.exe`)
- `MerryBlasters-<version>-ios.ipa` (once the iOS signing secrets are set)

The Mac and Windows apps aren't signed with a paid developer certificate, so the first launch needs
right-click > Open on a Mac, or "More info > Run anyway" on Windows.
