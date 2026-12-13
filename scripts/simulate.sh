#!/usr/bin/env bash
# Drive the iOS Simulator's location from Terminal (macOS, Xcode 14+).
#
#   scripts/simulate.sh set 48.8584 2.2945          # fixed location
#   scripts/simulate.sh route path/to/route.gpx 14   # play a GPX file at 14 m/s
#   scripts/simulate.sh clear                        # back to the Simulator's default
#
# Set SIM_DEVICE to a simulator UDID to target one that isn't "booted".
set -euo pipefail
DEVICE="${SIM_DEVICE:-booted}"

usage() { sed -n '2,8p' "$0"; exit 1; }

case "${1:-}" in
  set)
    [[ $# -eq 3 ]] || usage
    xcrun simctl location "$DEVICE" set "$2,$3"
    echo "Simulator location set to $2,$3"
    ;;
  route)
    [[ $# -ge 2 && -f "$2" ]] || usage
    SPEED="${3:-1.4}"
    # Pull lat/lon from <wpt>, <trkpt> and <rtept> (attributes in either order).
    POINTS=$(perl -0ne 'while (/<(?:\w+:)?(?:wpt|trkpt|rtept)\b([^>]*)>/g) { my $a=$1; my ($la)=$a=~/lat="([^"]+)"/; my ($lo)=$a=~/lon="([^"]+)"/; print "$la,$lo\n" if defined $la && defined $lo; }' "$2")
    COUNT=$(printf '%s\n' "$POINTS" | grep -c . || true)
    if [[ "$COUNT" -lt 2 ]]; then
      echo "Need at least 2 points in $2 (found $COUNT). For one point use: $0 set LAT LON" >&2
      exit 1
    fi
    # shellcheck disable=SC2086
    xcrun simctl location "$DEVICE" start --speed="$SPEED" $POINTS
    echo "Playing $COUNT points from $2 at $SPEED m/s"
    ;;
  clear)
    xcrun simctl location "$DEVICE" clear
    echo "Simulator location cleared"
    ;;
  *) usage ;;
esac
