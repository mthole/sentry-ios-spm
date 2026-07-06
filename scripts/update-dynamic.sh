#!/bin/bash
set -euo pipefail

# Rebuilds the stripped Sentry-Dynamic asset for a new Sentry version and wires it
# into Package.swift. getsentry's stock Sentry-Dynamic.xcframework ships ~7.6 MB of
# LC_ATOM_INFO linker metadata per slice (not needed at runtime, and neither `strip`
# nor `llvm-objcopy` can remove it), so we repackage it ourselves and host the result
# as a prerelease asset on this repo.
#
# Usage: ./scripts/update-dynamic.sh <version> [revision]
#   ./scripts/update-dynamic.sh 9.12.0        # -> tag 9.12.0-dynamic-stripped.1
#   ./scripts/update-dynamic.sh 9.12.0 2      # -> tag 9.12.0-dynamic-stripped.2
#
# Requires: gh (authenticated with push access to this repo), swift, lipo, codesign.
# After it finishes: review the Package.swift diff, commit, and push. The prerelease
# and its asset are created as a side effect and referenced by the new binaryTarget.

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
REPO="whopio/sentry-ios-spm"

VERSION="${1:-}"
REVISION="${2:-1}"
if [ -z "$VERSION" ]; then
  echo "Usage: ./scripts/update-dynamic.sh <version> [revision]"; exit 1
fi
TAG="${VERSION}-dynamic-stripped.${REVISION}"
UPSTREAM="https://github.com/getsentry/sentry-cocoa/releases/download/${VERSION}/Sentry-Dynamic.xcframework.zip"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "Downloading upstream dynamic xcframework for ${VERSION}..."
curl -fSL "$UPSTREAM" -o "$WORK/upstream.zip"

echo "Unzipping..."
ditto -x -k "$WORK/upstream.zip" "$WORK/in"

echo "Stripping LC_ATOM_INFO from every consumable slice..."
bash "$HERE/repack.sh" "$WORK/in/Sentry-Dynamic.xcframework" "$WORK/out/Sentry-Dynamic.xcframework"

echo "Repackaging..."
( cd "$WORK/out" && ditto -c -k --sequesterRsrc --keepParent Sentry-Dynamic.xcframework Sentry-Dynamic.xcframework.zip )
ASSET="$WORK/out/Sentry-Dynamic.xcframework.zip"

CHECKSUM="$(swift package compute-checksum "$ASSET")"
echo "Checksum: $CHECKSUM"

echo "Creating prerelease ${TAG} and uploading asset..."
gh release create "$TAG" --repo "$REPO" --prerelease \
  --title "${VERSION} dynamic (atom-info stripped) prerelease ${REVISION}" \
  --notes "Repackaged getsentry Sentry-Dynamic.xcframework ${VERSION} with LC_ATOM_INFO removed from every consumable slice. Public API unchanged. See scripts/update-dynamic.sh." \
  "$ASSET"

URL="https://github.com/${REPO}/releases/download/${TAG}/Sentry-Dynamic.xcframework.zip"

echo "Updating Package.swift Sentry-Dynamic binaryTarget..."
python3 - "$ROOT/Package.swift" "$URL" "$CHECKSUM" <<'PY'
import re, sys
path, url, checksum = sys.argv[1], sys.argv[2], sys.argv[3]
src = open(path).read()
# rewrite only the Sentry-Dynamic binaryTarget block's url + checksum
def repl(m):
    block = m.group(0)
    block = re.sub(r'url:\s*"[^"]*"', f'url: "{url}"', block)
    block = re.sub(r'checksum:\s*"[^"]*"', f'checksum: "{checksum}"', block)
    return block
pat = re.compile(r'\.binaryTarget\(\s*name:\s*"Sentry-Dynamic".*?\)', re.S)
src2, n = pat.subn(repl, src)
assert n == 1, f"expected exactly one Sentry-Dynamic binaryTarget, found {n}"
open(path, "w").write(src2)
print("  Package.swift updated")
PY

echo ""
echo "Done. Review the Package.swift diff, then commit and push:"
echo "  git add Package.swift && git commit -m 'Update Sentry-Dynamic to ${VERSION} (atom-info stripped)' && git push"
