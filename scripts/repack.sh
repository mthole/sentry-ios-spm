#!/bin/bash
set -euo pipefail
# Repacks Sentry-Dynamic.xcframework, excising LC_ATOM_INFO from every 64-bit arch
# of every slice. Arches the surgery can't safely handle (32-bit, unexpected layout)
# are left as-is so the xcframework stays structurally complete.
SRC="$1"          # path to unzipped Sentry-Dynamic.xcframework
DST="$2"          # output xcframework path
HERE="$(cd "$(dirname "$0")" && pwd)"

rm -rf "$DST"; cp -R "$SRC" "$DST"
# unsigned xcframework is valid for an SPM binaryTarget (Package.swift checksum is the
# integrity guard); drop the stale signature since we mutate the binaries.
rm -rf "$DST/_CodeSignature"

find "$DST" -type d -name '*.framework' | while read -r fw; do
  bin="$fw/Sentry"
  [ -f "$bin" ] || continue
  # macOS / Mac Catalyst use versioned bundles (binary is a symlink into Versions/);
  # Whop is iOS-only, so leave those pristine rather than flatten them.
  if [ -L "$bin" ]; then echo "  [$fw] versioned bundle: left pristine"; continue; fi
  arches=$(lipo -archs "$bin" 2>/dev/null || echo "")
  [ -z "$arches" ] && continue
  tmp=$(mktemp -d)
  newparts=()
  for a in $arches; do
    lipo "$bin" -thin "$a" -output "$tmp/$a" 2>/dev/null || { cp "$bin" "$tmp/$a"; }
    if python3 "$HERE/strip_atom.py" "$tmp/$a" "$tmp/$a.s" >/dev/null 2>&1; then
      mv "$tmp/$a.s" "$tmp/$a"
      echo "  [$fw] $a: stripped"
    else
      echo "  [$fw] $a: left as-is (unsupported)"
    fi
    newparts+=("$tmp/$a")
  done
  if [ "${#newparts[@]}" -eq 1 ]; then
    cp "${newparts[0]}" "$bin"
  else
    lipo -create "${newparts[@]}" -output "$bin"
  fi
  rm -rf "$tmp"
  # ad-hoc re-sign the framework (any prior signature is now invalid); Xcode
  # re-signs embedded frameworks with the app identity at archive time anyway.
  codesign -f -s - "$fw" >/dev/null 2>&1 && echo "  [$fw] re-signed" || echo "  [$fw] SIGN FAILED"
done
echo "done."
