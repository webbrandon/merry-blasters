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

## Controls

| | Snowballs | Jingle bell bomb | Move |
| --- | --- | --- | --- |
| Keyboard | Space, Z or J | X, K, C or Shift | Arrows or A/D |
| Gamepad | A / Cross, RB, RT | B, X, Y, LB, LT | D-pad or left stick |
| Phone or tablet | FIRE button (or hold a finger on the game) | BELL button | Drag, or Tilt to steer (a drag takes over while your finger is down) |
| Android app | Volume up | Volume down | as above |

Other keys: **G** opens the Gift Calendar, **H** the high scores, **M** turns all sound on or off,
**P** or **Esc** pauses. On a gamepad, left and right on the title open the Gift Calendar and the high scores.

The volume keys only fire during play, so they still change the volume on menus. Letting go of any
fire button (on screen, volume key, mouse or keyboard) always stops the snowballs, even if the
game paused or the app lost focus while it was held.
The jingle bell bomb bursts on whatever it touches and clears nearby coal. You carry up to 5; they
refill over time (fast in Little Elf mode) and from bell pickups.

## Characters

- **Enemies:** Gumdrop Gremlin, Fruitcake, Pine Dart, Ember Dart, **Nutcracker** (takes two hits) and
  **Present Mimic** (pops open into two gremlins).
- **Bosses**, taking turns every fifth wave: **The Humbug** (triple coal), **The Snow Golem** (icicle rain)
  and **The Coal Baron** (aimed coal bursts).
- **Helpers and power-ups:** Candy Cane (double shot), Gift (shield), Ornament (bonus), Jingle Bell (+1 bomb), **Hot Cocoa** (rapid fire for 8 seconds),
  **Elf Wingman** (flies beside you and fires for 10 seconds), Star (freezes everyone), Santa Hat (1UP).

## Daily gifts

There is a different present for every day of the year (366, so leap day has one too). The present
on the opening screen unwraps today's gift: a **sleigh paint**, a **snowball style** or a
**keepsake**. A new paint or snowball style goes straight onto your sleigh. The **Gift Calendar**
(GIFTS on the title screen) shows every day: collected gifts, today's, the days you missed and
the ones still to come. Pick a collected paint or snowball style and choose **Use it** to switch
back to it. Beating a boss unwraps the most recent gift you missed. A few holidays have special
gifts, like Santa's Golden Sleigh on December 25. Gifts are saved on each device.

## High scores and sound

A score that makes the top 10 asks for a name (type it, or tap the letters on a phone). The table
is kept on each device and shows which pilot set each score. **SOUND** on the title screen and
the pause menu has separate switches for music and sound effects, on every platform.

## Phones

On phones the playfield stretches to fill the screen's height. On the title screen, tap
**Tilt to steer** to fly the sleigh by tilting the phone left and right (keep a finger down to
fire). The way you hold the phone when a game starts counts as level. The setting is remembered.

## Gift site and cards

The **Gift site** workflow publishes to GitHub Pages on every push to main:

- `https://webbrandon.github.io/merry-blasters/` is the holiday invite: full-page art, a Play button
  and download buttons for Android, Mac and Windows. The buttons find the newest release that has each
  file, so they keep working as new versions come out. iPhone and iPad players use Play, then
  Share > Add to Home Screen.
- Add `?to=Grandma` for a personal invite. The name carries into the game's gift tag.
- `play.html` is the game itself; `gift.html` makes a holiday card for each name, with a QR code to
  their invite, and downloads them as a PDF in 5×7 in, 4×6 in, A6, or four to a Letter or A4 sheet with cut lines.
  The PDF and QR drawing use jsPDF and qrcode-generator (both MIT), kept in `web/`.

One-time setup: in the repo's Settings > Pages, set Source to **GitHub Actions**.

## Signing for iPhone and Mac

`ios/` wraps the game in a small Swift app (XcodeGen spec in `ios/project.yml`). Every push runs
unsigned check builds for iPhone and Mac. Release builds sign with your Apple Developer account once
these repository secrets exist. Without them, Mac apps are ad-hoc signed and no iPhone file is made.

| Secret | Used for | What it is |
| --- | --- | --- |
| `APPLE_TEAM_ID` | iPhone | Team ID from developer.apple.com > Account > Membership details |
| `IOS_CERT_P12_BASE64` | iPhone | **Apple Distribution** certificate exported as .p12, base64 |
| `IOS_CERT_PASSWORD` | iPhone | Password you gave that .p12 |
| `IOS_PROFILE_BASE64` | iPhone | Provisioning profile for `ai.gestura.merryblasters`, base64 |
| `MAC_CERT_P12_BASE64` | Mac | **Developer ID Application** certificate exported as .p12, base64 |
| `MAC_CERT_PASSWORD` | Mac | Password you gave that .p12 |
| `ASC_KEY_ID` | Mac notarizing | App Store Connect API key ID |
| `ASC_ISSUER_ID` | Mac notarizing | App Store Connect issuer ID |
| `ASC_KEY_P8_BASE64` | Mac notarizing | The downloaded AuthKey_XXXX.p8, base64 |

Steps on your Mac:

1. **Certificates:** Xcode > Settings > Accounts > your team > Manage Certificates > `+` >
   *Apple Distribution*, then `+` > *Developer ID Application*. In Keychain Access, right-click
   each one under My Certificates > Export as .p12 with a password.
2. **App ID and profile:** developer.apple.com > Certificates, IDs & Profiles > Identifiers > `+`
   App ID `ai.gestura.merryblasters`. Then Profiles > `+` > *App Store Connect* (for TestFlight) or
   *Ad Hoc* (registered iPhones only), pick that App ID and the Apple Distribution certificate,
   and download it.
3. **API key (for notarizing Mac apps):** App Store Connect > Users and Access > Integrations >
   App Store Connect API > `+`, access *Developer*. Download the .p8 (only offered once) and note the
   Key ID and Issuer ID.
4. **Secrets:** from the folder with those files, with the GitHub CLI signed in:

```
R=webbrandon/merry-blasters
gh secret set APPLE_TEAM_ID -R $R            # paste your Team ID when asked
base64 -i distribution.p12 | gh secret set IOS_CERT_P12_BASE64 -R $R
gh secret set IOS_CERT_PASSWORD -R $R        # type the .p12 password when asked
base64 -i MerryBlasters.mobileprovision | gh secret set IOS_PROFILE_BASE64 -R $R
base64 -i developer-id.p12 | gh secret set MAC_CERT_P12_BASE64 -R $R
gh secret set MAC_CERT_PASSWORD -R $R
gh secret set ASC_KEY_ID -R $R
gh secret set ASC_ISSUER_ID -R $R
base64 -i AuthKey_XXXX.p8 | gh secret set ASC_KEY_P8_BASE64 -R $R
gh variable set IOS_EXPORT_METHOD -R $R --body app-store-connect   # only if you made an App Store Connect profile
```

`IOS_EXPORT_METHOD` is `release-testing` (Ad Hoc) unless you set it.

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
- `MerryBlasters-<version>-ios.ipa` (once the iPhone signing secrets are set)

The Mac and Windows apps aren't signed with a paid developer certificate, so the first launch needs
right-click > Open on a Mac, or "More info > Run anyway" on Windows.
