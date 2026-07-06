# sentry-ios-spm

Lightweight SPM wrapper for Sentry iOS. Downloads only the static xcframework (286 MB) instead of all 5 variants from the official repo (2.2 GB).

## Usage

Static (default) — one statically linked copy per Mach-O:

```swift
.package(url: "https://github.com/whopio/sentry-ios-spm.git", .upToNextMajor(from: "9.8.0"))
```

```swift
.product(name: "Sentry", package: "sentry-ios-spm")
```

Dynamic — one shared `Sentry.framework` dylib linked by every target, so the SDK
ships once instead of being statically duplicated:

```swift
.product(name: "Sentry-Dynamic", package: "sentry-ios-spm")
```

The `Sentry-Dynamic` product does **not** resolve to getsentry's stock dynamic
xcframework. That artifact carries ~7.6 MB of `LC_ATOM_INFO` linker metadata per
slice (not needed at runtime, and neither `strip` nor `llvm-objcopy` can remove it),
which would make the shared-dylib swap a net size regression. Instead it points at a
repackaged, atom-info-stripped asset hosted on this repo's releases (tag
`<version>-dynamic-stripped.<n>`). The public API is byte-identical to upstream; the
ios-arm64 slice drops from ~11.3 MB to ~3.4 MB.

## Updating to a new Sentry version

```bash
git clone git@github.com:whopio/sentry-ios-spm.git
cd sentry-ios-spm
./update.sh 9.9.0
# Review the diff, then:
git push origin main --tags
```

The script downloads the xcframework, computes the checksum, updates `Package.swift`, commits, and tags. After pushing, update `packagebot.yml` in the monorepo to the new version and run `make layers`.

`update.sh` only refreshes the **static** `Sentry` target. The dynamic target ships a
repackaged (atom-info-stripped) asset, so it has its own update step:

```bash
./scripts/update-dynamic.sh 9.12.0
# Review the Package.swift diff, then:
git add Package.swift && git commit -m "Update Sentry-Dynamic to 9.12.0 (atom-info stripped)" && git push
```

`scripts/update-dynamic.sh` downloads getsentry's dynamic xcframework, runs
`scripts/repack.sh` (which drives `scripts/strip_atom.py` to excise `LC_ATOM_INFO`
from every consumable slice and re-signs each framework), rezips, computes the
checksum, creates a `<version>-dynamic-stripped.<n>` prerelease with the asset, and
rewrites the `Sentry-Dynamic` binaryTarget. Requires `gh` with push access. Bump the
revision suffix (2nd arg) if you need to re-cut the same Sentry version.

## Why?

The official `getsentry/sentry-cocoa` Package.swift defines 5 binary targets (static, dynamic, ARM64e variants). SPM downloads **all** of them regardless of which product you depend on. This wrapper exposes only the two we use: the static `Sentry` xcframework and a repackaged, size-optimized `Sentry-Dynamic`.
