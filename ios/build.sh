#!/usr/bin/env bash
# Builds the iPhone app on a macOS runner.
# With the IOS_* signing secrets set, it archives and exports a signed .ipa.
# Without them, it does an unsigned check build so problems show up early.
set -euo pipefail
cd "$(dirname "$0")/.."
V="${V:-$(tr -d '[:space:]' < VERSION)}"
IFS=. read -r MA MI PA <<< "$V"; BUILD=$((MA * 10000 + MI * 100 + PA))
perl -pi -e "s/^const VERSION='[^']*';/const VERSION='$V';/" web/index.html
mkdir -p ios/Resources/www && cp web/index.html ios/Resources/www/index.html
command -v xcodegen >/dev/null || brew install xcodegen
(cd ios && xcodegen generate)
COMMON=(-project ios/MerryBlasters.xcodeproj -scheme MerryBlasters -configuration Release
        -sdk iphoneos -destination 'generic/platform=iOS'
        MARKETING_VERSION="$V" CURRENT_PROJECT_VERSION="$BUILD")

if [ -z "${IOS_CERT_P12:-}" ] || [ -z "${IOS_PROFILE:-}" ] || [ -z "${IOS_TEAM_ID:-}" ]; then
  echo "::notice::iOS signing secrets aren't set yet, so this is an unsigned check build and no .ipa is made."
  xcodebuild "${COMMON[@]}" CODE_SIGNING_ALLOWED=NO -quiet build
  exit 0
fi

# Temporary keychain with the distribution certificate.
KC="$RUNNER_TEMP/mb.keychain-db"; KCP="$(uuidgen)"
security create-keychain -p "$KCP" "$KC"
security set-keychain-settings -lut 21600 "$KC"
security unlock-keychain -p "$KCP" "$KC"
echo "$IOS_CERT_P12" | base64 --decode > "$RUNNER_TEMP/cert.p12"
security import "$RUNNER_TEMP/cert.p12" -P "${IOS_CERT_PASSWORD:-}" -A -t cert -f pkcs12 -k "$KC"
security set-key-partition-list -S apple-tool:,apple: -k "$KCP" "$KC" >/dev/null
security list-keychains -d user -s "$KC" $(security list-keychains -d user | tr -d '"')
rm -f "$RUNNER_TEMP/cert.p12"
# iPhone apps are signed with an Apple Distribution certificate for Ad Hoc, TestFlight and the App Store
# alike (Developer ID is Mac-only). Where it can be installed is set by the profile and IOS_EXPORT_METHOD.
if ! security find-identity -v -p codesigning "$KC" | grep -qE '"(Apple|iPhone) Distribution:'; then
  echo "::error::IOS_CERT_P12_BASE64 must be an Apple Distribution certificate."
  security find-identity -v -p codesigning "$KC"; exit 1
fi

# Provisioning profile.
PROFILE="$RUNNER_TEMP/mb.mobileprovision"
echo "$IOS_PROFILE" | base64 --decode > "$PROFILE"
security cms -D -i "$PROFILE" > "$RUNNER_TEMP/profile.plist"
P_UUID=$(/usr/libexec/PlistBuddy -c 'Print UUID' "$RUNNER_TEMP/profile.plist")
P_NAME=$(/usr/libexec/PlistBuddy -c 'Print Name' "$RUNNER_TEMP/profile.plist")
for d in "$HOME/Library/MobileDevice/Provisioning Profiles" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"; do
  mkdir -p "$d"; cp "$PROFILE" "$d/$P_UUID.mobileprovision"
done

METHOD="${IOS_EXPORT_METHOD:-release-testing}"   # release-testing = Ad Hoc; app-store-connect = TestFlight / App Store
xcodebuild "${COMMON[@]}" -archivePath "$RUNNER_TEMP/MB.xcarchive" \
  CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="$IOS_TEAM_ID" CODE_SIGN_IDENTITY="Apple Distribution" \
  PROVISIONING_PROFILE_SPECIFIER="$P_NAME" -quiet archive

cat > "$RUNNER_TEMP/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>$METHOD</string>
  <key>teamID</key><string>$IOS_TEAM_ID</string>
  <key>signingStyle</key><string>manual</string>
  <key>signingCertificate</key><string>Apple Distribution</string>
  <key>provisioningProfiles</key><dict><key>ai.gestura.merryblasters</key><string>$P_NAME</string></dict>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath "$RUNNER_TEMP/MB.xcarchive" \
  -exportPath "$RUNNER_TEMP/export" -exportOptionsPlist "$RUNNER_TEMP/export.plist"
cp "$RUNNER_TEMP"/export/*.ipa "MerryBlasters-$V-ios.ipa"
security delete-keychain "$KC"
echo "Built MerryBlasters-$V-ios.ipa ($METHOD)"
