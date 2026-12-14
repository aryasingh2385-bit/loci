#!/usr/bin/env bash
# Downloads the prebuilt idevice libraries that CI published on this repo's newest release.
# Run once on a Mac before building Loci in Xcode:  ./scripts/fetch-idevice.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO="${LOCI_REPO:-$( (git -C "$ROOT" config --get remote.origin.url 2>/dev/null || true) | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##')}"
REPO="${REPO:-aryasingh2385-bit/loci}"   # also works from a "Download ZIP" copy
URL="https://github.com/$REPO/releases/latest/download/idevice-vendor.zip"
echo "Downloading $URL"
# Before the GitHub repo was renamed it was called "loki"; GitHub redirects that name.
curl -fL "$URL" -o "$ROOT/Vendor/idevice/idevice-vendor.zip" || \
  curl -fL "https://github.com/aryasingh2385-bit/loki/releases/latest/download/idevice-vendor.zip" -o "$ROOT/Vendor/idevice/idevice-vendor.zip"
(cd "$ROOT/Vendor/idevice" && unzip -o -q idevice-vendor.zip && rm idevice-vendor.zip)
ls "$ROOT/Vendor/idevice/include" "$ROOT/Vendor/idevice/ios" "$ROOT/Vendor/idevice/sim"
echo "Done. Open Loci.xcodeproj and press Run."
