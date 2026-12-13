#!/usr/bin/env bash
# Builds the idevice FFI static libraries for iPhone and the iOS Simulator (macOS only).
# Requires Xcode and Rust (https://rustup.rs). CI runs this; you normally don't need to.
set -euo pipefail
VERSION="${IDEVICE_VERSION:-v0.1.68}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/Vendor/idevice"
WORK="${TMPDIR:-/tmp}/idevice-$VERSION"

if [[ ! -d "$WORK" ]]; then
  git clone --depth 1 --branch "$VERSION" https://github.com/jkcoxson/idevice "$WORK"
fi
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
(cd "$WORK/ffi" && cargo build --release --target aarch64-apple-ios && cargo build --release --target aarch64-apple-ios-sim)

mkdir -p "$OUT/include" "$OUT/ios" "$OUT/sim"
cp "$WORK/ffi/idevice.h" "$OUT/include/idevice.h"
cp "$OUT/module.modulemap.template" "$OUT/include/module.modulemap"
cp "$WORK/target/aarch64-apple-ios/release/libidevice_ffi.a" "$OUT/ios/"
cp "$WORK/target/aarch64-apple-ios-sim/release/libidevice_ffi.a" "$OUT/sim/"
echo "idevice $VERSION ready in $OUT"
