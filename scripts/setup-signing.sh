#!/usr/bin/env bash
# Writes Config/Local.xcconfig (ignored by git) with your Team ID and bundle ID,
# so Xcode signs Loci with your Apple ID and `git pull` never conflicts.
#
# Usage: ./scripts/setup-signing.sh [TEAM_ID] [BUNDLE_ID]   (pass "" as TEAM_ID to auto-detect it)
# With no arguments it looks for the values you set earlier in Xcode (in a
# `git stash`, or in uncommitted project changes), then in your Mac's keychain.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=Config/Local.xcconfig

TEAM="${1:-}"
BUNDLE="${2:-}"

# Values from an older project file you edited in Xcode.
OLD=""
if git stash list 2>/dev/null | grep -q .; then OLD+=$(git stash show -p 'stash@{0}' -- Loci.xcodeproj/project.pbxproj Loki.xcodeproj/project.pbxproj 2>/dev/null || true); fi
OLD+=$(git diff -- Loci.xcodeproj/project.pbxproj 2>/dev/null || true)
if [[ -z "$TEAM" ]]; then
  TEAM=$(printf '%s\n' "$OLD" | sed -n 's/^+[[:space:]]*DEVELOPMENT_TEAM = \([A-Z0-9]\{10\}\);.*/\1/p' | head -1)
fi
if [[ -z "$BUNDLE" ]]; then
  BUNDLE=$(printf '%s\n' "$OLD" | sed -n 's/^+[[:space:]]*PRODUCT_BUNDLE_IDENTIFIER = "\{0,1\}\([^";]*\)"\{0,1\};.*/\1/p' \
    | grep -v '\.tests$' | grep -v '\.widgets$' | grep -v '^com\.example\.' | grep -v '\$' | head -1 || true)
fi

# Team ID from the "Apple Development" certificate Xcode created for you.
if [[ -z "$TEAM" ]]; then
  TEAMS=$(security find-certificate -a -c "Apple Development" -p 2>/dev/null \
    | awk '/BEGIN CERT/{c=""} {c=c $0 "\n"} /END CERT/{print c | "openssl x509 -noout -subject -nameopt multiline"; close("openssl x509 -noout -subject -nameopt multiline")}' \
    | sed -n 's/.*organizationalUnitName *= *\([A-Z0-9]\{10\}\).*/\1/p' | sort -u)
  COUNT=$(printf '%s' "$TEAMS" | grep -c . || true)
  if [[ "$COUNT" == "1" ]]; then TEAM="$TEAMS"; fi
  if [[ "$COUNT" -gt 1 ]]; then echo "Found several teams: $(echo $TEAMS)"; fi
fi

if [[ -z "$TEAM" ]]; then
  echo "Couldn't find your Team ID."
  echo "In Xcode: Settings > Accounts > your Apple ID > Manage Certificates is where the Personal Team lives;"
  echo "or pick the team once in Signing & Capabilities, then run this script again."
  read -r -p "Team ID (10 characters, or leave empty to pick it in Xcode): " TEAM
fi
if [[ -z "$BUNDLE" ]]; then
  read -r -p "Bundle ID you used before (e.g. com.yourname.loci): " BUNDLE
fi
[[ -n "$BUNDLE" ]] || { echo "A bundle ID is needed."; exit 1; }
if ! [[ "$BUNDLE" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]]; then
  echo "\"$BUNDLE\" isn't a valid bundle ID. Use letters, numbers and dots, like com.yourname.loci."
  echo "Run again with it given directly:  ./scripts/setup-signing.sh \"\" com.yourname.loci"
  exit 1
fi
if [[ -n "$TEAM" ]] && ! [[ "$TEAM" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "\"$TEAM\" isn't a Team ID (10 capital letters/digits). Leaving it empty; pick your team in Xcode."
  TEAM=""
fi

cat > "$OUT" <<CONF
// Your own signing settings. Git ignores this file.
LOCI_TEAM = $TEAM
LOCI_BUNDLE_ID = $BUNDLE
CONF
echo "Saved $OUT:"
cat "$OUT"
echo "Open Loci.xcodeproj and press Run."
