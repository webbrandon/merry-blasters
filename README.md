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
