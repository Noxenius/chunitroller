# Building a sideloadable IPA

This project is a normal Xcode app. An `.ipa` can only be produced by Apple's
toolchain, so the build has to happen on macOS (or on GitHub's macOS runners).
Everything else — the source, the project file, the signing-disabled build
settings — is already set up.

## Option A — GitHub Actions (no Mac needed)

The repo already contains `.github/workflows/release-ipa.yml`, which builds an
**unsigned** IPA with code signing disabled and attaches it to a release.

1. Push this folder to a GitHub repository (or fork
   `OWCramer/Brokenithm-SwiftUI` and copy these files over it).
2. Open **Actions → Release IPA → Run workflow** on `main`.
3. When the run finishes, download the `Brokenithm-SwiftUI-<version>-unsigned.ipa`
   artifact from the run summary.

Publishing a GitHub release tagged `v1.1.0` does the same thing automatically and
attaches the IPA plus its `.sha256` to the release.

## Option B — Local macOS build

Requires Xcode 16 or newer (the project targets iOS 18).

```bash
./scripts/build-unsigned-ipa.sh          # uses MARKETING_VERSION from the project
./scripts/build-unsigned-ipa.sh 1.1.0    # or pass a version explicitly
```

The script writes `Brokenithm-SwiftUI-<version>-unsigned.ipa` and its `.sha256`
next to itself. It is the same command sequence the CI workflow uses:
`xcodebuild` with `CODE_SIGNING_ALLOWED=NO`, then zip the `.app` into
`Payload/`.

## Installing on the iPad

1. Copy the `.ipa` to the machine running your sideloading tool.
2. Install it with [Sideloadly](https://sideloadly.io) or
   [AltStore](https://altstore.io), signing in with your own Apple ID.
3. On the iPad, open **Settings → General → VPN & Device Management** and trust
   your developer profile if iOS asks.
4. Free Apple IDs have to re-sign every 7 days; a paid developer account does not.

## Verifying it still talks to backflow

Nothing in the wire protocol changed, so no server-side update is needed:

- the app still listens on TCP **24864** and advertises `_brokenithm._tcp.`
- it still sends `WEL` on connect, `INP` (`41 49 4E 50` + 6 air + 32 slider bytes)
  for input, `FNC` for coin/card and `AIR` for the air toggle
- it still parses `cLED` feedback for the slider lighting

That is the same protocol backflow's `input.brokenithm` backend, slidershim,
Brokenithm-Evolved and the original Brokenithm server already speak.

## What changed in this build

- New **Touch Settings** sheet in the top-right menu.
- **Release Delay** (0–250 ms, 1 ms steps, default 40 ms) keeps a tile or air
  zone pressed briefly after the finger leaves it, so two fingers resting near a
  border cannot emit a burst of press/release packets.
- **Per-tile sensitivity** for all 16 tiles (0–100 %, default 100 %). Lower
  values shrink the band that can start a press, which removes accidental
  neighbour hits; a finger that already owns a tile keeps it, so slides still
  cross borders cleanly.
- Packets are only sent when the resulting state actually changes, instead of on
  every touch move.
- Zones are released when the app goes to the background, so nothing sticks.
