# SafeCheck Coding

Local development workspace for rebuilding SafeCheck as an iOS/Swift app.

**Status (2026-12-01):** experiment — evaluating `qwen/qwen3-coder-flash`
(the model expected to be good at coding) while rebuilding SafeCheck. Clean
local git repo, ready for a future push to Jim's GitHub remote once work is
underway.

## Goal

Rebuild a new version of SafeCheck that runs on:
- iOS Simulator
- iPhone 16e and other devices
- Jim's Mac M4 mini
- then Jim's physical iPhone

If a satisfactory version is produced, Jim decides which SafeCheck version
goes forward into Apple TestFlight for the first beta tests.

## Build

Until an `.xcodeproj` is generated, this directory hosts planning / scratch
notes. Once the Xcode project exists, build with:

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -scheme SafeCheck -destination 'platform=iOS Simulator,name=iPhone 16e'
```

(Toolchain present: macOS arm64, Xcode 26.1.1.)

## Hygiene

- `.gitignore` covers `xcuserdata/`, `build/`, `DerivedData/`, and all
  credential/signing files.
- No credentials are tracked. If a definition environment key, signing key,
  or provisioning profile is ever added, it must stay out of git.
