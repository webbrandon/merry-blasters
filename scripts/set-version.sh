#!/usr/bin/env bash
# Usage: scripts/set-version.sh 1.0.1
# Sets the version everywhere. Then commit, tag and push to build a release:
#   git commit -am "Version 1.0.1" && git tag v1.0.1 && git push origin main v1.0.1
set -euo pipefail
V="${1:?give a version like 1.0.1}"
[[ "$V" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Version must look like 1.2.3"; exit 1; }
cd "$(dirname "$0")/.."
echo "$V" > VERSION
sed -i.bak "s/^const VERSION='[^']*';/const VERSION='$V';/" web/index.html && rm web/index.html.bak
sed -i.bak "s/\"version\":\"[^\"]*\"/\"version\":\"$V\"/" mac/app/package.json && rm mac/app/package.json.bak
IFS=. read -r MA MI PA <<< "$V"
sed -i.bak "s/MARKETING_VERSION: \"[^\"]*\"/MARKETING_VERSION: \"$V\"/; s/CURRENT_PROJECT_VERSION: \"[^\"]*\"/CURRENT_PROJECT_VERSION: \"$((MA*10000+MI*100+PA))\"/" ios/project.yml && rm ios/project.yml.bak
echo "Version set to $V"
