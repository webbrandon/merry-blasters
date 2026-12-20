#!/usr/bin/env bash
# Builds the Mac apps (Apple Silicon + Intel) on a macOS runner.
# With MAC_CERT_P12 (a Developer ID Application certificate) it signs with hardened runtime;
# with ASC_KEY_ID/ASC_ISSUER_ID/ASC_KEY_P8 too, it notarizes and staples them so they open
# without warnings. Without those secrets it falls back to ad-hoc signing.
set -euo pipefail
cd "$(dirname "$0")"
V="${V:-$(tr -d '[:space:]' < ../VERSION)}"
npm ci
perl -pi -e "s/^const VERSION='[^']*';/const VERSION='$V';/" ../web/index.html
cp ../web/index.html app/index.html
(cd app && npm pkg set version="$V")

SIGN=()
if [ -n "${MAC_CERT_P12:-}" ]; then
  KC="$RUNNER_TEMP/mac.keychain-db"; KCP="$(uuidgen)"
  security create-keychain -p "$KCP" "$KC"
  security set-keychain-settings -lut 21600 "$KC"
  security unlock-keychain -p "$KCP" "$KC"
  echo "$MAC_CERT_P12" | base64 --decode > "$RUNNER_TEMP/mac.p12"
  security import "$RUNNER_TEMP/mac.p12" -P "${MAC_CERT_PASSWORD:-}" -A -t cert -f pkcs12 -k "$KC"
  security set-key-partition-list -S apple-tool:,apple:,codesign: -k "$KCP" "$KC" >/dev/null
  security list-keychains -d user -s "$KC" $(security list-keychains -d user | tr -d '"')
  rm -f "$RUNNER_TEMP/mac.p12"
  # Apps shared outside the Mac App Store must use a Developer ID Application certificate.
  if ! security find-identity -v -p codesigning "$KC" | grep -q '"Developer ID Application:'; then
    echo "::error::MAC_CERT_P12_BASE64 must be a Developer ID Application certificate (for apps shared outside the App Store)."
    security find-identity -v -p codesigning "$KC"; exit 1
  fi
  SIGN=(--osx-sign.identity="Developer ID Application")   # hardened runtime, Electron's default entitlements
  echo "Signing with a Developer ID certificate"
else
  echo "::notice::Mac signing secrets aren't set yet, so the Mac apps are ad-hoc signed."
fi

npx electron-packager app "Merry Blasters" --platform=darwin --arch=arm64,x64 \
  --icon=icon.icns --app-bundle-id=ai.gestura.merryblasters \
  --app-version="$V" --build-version="$V" \
  --app-category-type=public.app-category.arcade-games --out=dist --overwrite ${SIGN[@]+"${SIGN[@]}"}

if [ ${#SIGN[@]} -gt 0 ]; then
  UUID_RE='^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
  if [ -z "${ASC_KEY_P8:-}" ] || [ -z "${ASC_KEY_ID:-}" ] || [ -z "${ASC_ISSUER_ID:-}" ]; then
    echo "::warning::No complete App Store Connect API key, so the Mac apps are signed but not notarized."
  elif ! [[ "$ASC_ISSUER_ID" =~ $UUID_RE ]]; then
    echo "::warning::ASC_ISSUER_ID isn't the Issuer ID (it should look like 69a6de7e-xxxx-xxxx-xxxx-xxxxxxxxxxxx), so the Mac apps are signed but not notarized."
  else
    KEYFILE="$RUNNER_TEMP/AuthKey.p8"; echo "$ASC_KEY_P8" | base64 --decode > "$KEYFILE"
  fi
fi
for a in arm64 x64; do
  app="dist/Merry Blasters-darwin-$a/Merry Blasters.app"
  [ ${#SIGN[@]} -eq 0 ] && codesign --force --deep --sign - --entitlements ent.plist "$app"
  codesign --verify --deep --strict "$app"
  zip="$GITHUB_WORKSPACE/MerryBlasters-$V-mac-$a.zip"
  ditto -c -k --keepParent "$app" "$zip"
  if [ -n "${KEYFILE:-}" ]; then
    xcrun notarytool submit "$zip" --key "$KEYFILE" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID" --wait
    xcrun stapler staple "$app"
    rm "$zip"; ditto -c -k --keepParent "$app" "$zip"
  fi
done
[ -n "${KEYFILE:-}" ] && rm -f "$KEYFILE"
[ -n "${KC:-}" ] && security delete-keychain "$KC"
exit 0
