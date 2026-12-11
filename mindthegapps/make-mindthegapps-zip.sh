#!/usr/bin/env bash
#
# Builds the TWRP-flashable MindTheGapps installer for the gts210wifi:
#
#   ./make-mindthegapps-zip.sh [output-dir]
#
# Output: gts210wifi-mindthegapps-installer.zip. It holds installer/update-binary
# and a static fsck.erofs, so it is built once and works with any MindTheGapps
# release whose installer still has the lines it changes: it installs the
# newest MindTheGapps-*-arm-*.zip in its own folder on the tablet. Copy the zip
# next to a MindTheGapps zip and flash it in TWRP. Needs zip.
#
# fsck.erofs is the fsck.erofs.static module of external/erofs-utils (from
# gts210wifi-patches external_erofs-utils 0001), or $FSCK_EROFS. It isn't
# installable, so build it by its output path after breakfast gts210wifi:
#   m out/soong/.intermediates/external/erofs-utils/fsck.erofs.static/android_arm_armv8-a_cortex-a53/fsck.erofs.static

set -euo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
out="${1:-$PWD}"

top="$(cd -- "$here/../../../.." && pwd)"
fsck="${FSCK_EROFS:-$top/out/soong/.intermediates/external/erofs-utils/fsck.erofs.static/android_arm_armv8-a_cortex-a53/fsck.erofs.static}"
if [ ! -f "$fsck" ]; then
    echo "make-mindthegapps-zip.sh: $fsck not found; build it with m $fsck (relative to the source tree)" >&2
    exit 1
fi
if ! file -b "$fsck" | grep -q 'ARM.*statically linked'; then
    echo "make-mindthegapps-zip.sh: $fsck is not a static ARM binary" >&2
    exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/zip/META-INF/com/google/android"
cp "$here/installer/update-binary" "$work/zip/META-INF/com/google/android/update-binary"
echo "# Dummy file; update-binary does the work" > "$work/zip/META-INF/com/google/android/updater-script"
mkdir -p "$work/zip/bin"
cp "$fsck" "$work/zip/bin/fsck.erofs"
chmod 755 "$work/zip/bin/fsck.erofs"

mkdir -p "$out"
out="$(cd -- "$out" && pwd)"    # absolute: the zip is made from inside $work
installer="$out/gts210wifi-mindthegapps-installer.zip"
rm -f "$installer"

# Fixed timestamps and no extra attributes: the same script gives the same zip.
find "$work/zip" -exec touch -h -d '2008-01-01 00:00:00 UTC' {} +
(cd "$work/zip" && TZ=UTC zip -q -X -r "$installer" META-INF bin)

echo "$installer"
