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

NOTARY=()
if [ ${#SIGN[@]} -gt 0 ]; then
  UUID_RE='^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
  if [ -z "${ASC_KEY_P8:-}" ] || [ -z "${ASC_KEY_ID:-}" ]; then
    echo "::warning::No App Store Connect API key, so the Mac apps are signed but not notarized."
  else
    KEYFILE="$RUNNER_TEMP/AuthKey.p8"; echo "$ASC_KEY_P8" | base64 --decode > "$KEYFILE"
    NOTARY=(--key "$KEYFILE" --key-id "$ASC_KEY_ID")
    if [[ "${ASC_ISSUER_ID:-}" =~ $UUID_RE ]]; then NOTARY+=(--issuer "$ASC_ISSUER_ID")   # team key
    else echo "::notice::ASC_ISSUER_ID isn't a UUID, so notarizing as an individual API key (no issuer)."; fi
  fi
fi
for a in arm64 x64; do
  app="dist/Merry Blasters-darwin-$a/Merry Blasters.app"
  [ ${#SIGN[@]} -eq 0 ] && codesign --force --deep --sign - --entitlements ent.plist "$app"
  codesign --verify --deep --strict "$app"
  zip="$GITHUB_WORKSPACE/MerryBlasters-$V-mac-$a.zip"
  ditto -c -k --keepParent "$app" "$zip"
  if [ ${#NOTARY[@]} -gt 0 ]; then
    if xcrun notarytool submit "$zip" "${NOTARY[@]}" --wait --timeout 30m > "$RUNNER_TEMP/notary.txt" 2>&1 && grep -q "status: Accepted" "$RUNNER_TEMP/notary.txt"; then
      xcrun stapler staple "$app"
      rm "$zip"; ditto -c -k --keepParent "$app" "$zip"
      echo "Notarized $a"
    else
      cat "$RUNNER_TEMP/notary.txt"
      echo "::warning::Apple didn't accept notarizing for $a, so it ships signed but not notarized."
    fi
  fi
done
# Check every Mac app the way a Mac will: who signed it, and whether Gatekeeper accepts it.
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/stdout}"
echo "### Mac signing check (v$V)" >> "$SUMMARY"
echo "| App | Signed by | Notarized | Gatekeeper |" >> "$SUMMARY"
echo "| --- | --- | --- | --- |" >> "$SUMMARY"
for a in arm64 x64; do
  app="dist/Merry Blasters-darwin-$a/Merry Blasters.app"
  AUTH=$(codesign -dv --verbose=4 "$app" 2>&1 | sed -n 's/^Authority=//p' | head -1 || true)
  STAPLE=no; xcrun stapler validate "$app" >/dev/null 2>&1 && STAPLE=yes
  GK=$( (spctl -a -t exec -vv "$app" 2>&1 || true) | head -2 | tr '\n' ' ' | sed 's/.*: //'); GK=${GK:-unknown}
  echo "| $a | ${AUTH:-ad-hoc} | $STAPLE | $GK |" | tee -a "$SUMMARY"
  if [ ${#SIGN[@]} -gt 0 ]; then
    case "$AUTH" in "Developer ID Application:"*) ;; *) echo "::error::$a is not signed with Developer ID ($AUTH)"; exit 1;; esac
    codesign -dv --verbose=4 "$app" 2>&1 | grep -q 'flags=.*runtime' || { echo "::error::$a is missing the hardened runtime"; exit 1; }
    [ "$STAPLE" = yes ] || echo "::warning::$a is Developer ID signed but not notarized, so macOS will ask before opening it."
  fi
done
[ -n "${KEYFILE:-}" ] && rm -f "$KEYFILE"
[ -n "${KC:-}" ] && security delete-keychain "$KC"
exit 0
