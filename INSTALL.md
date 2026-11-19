# Building a sideloadable IPA

This project is a normal Xcode app. An `.ipa` can only be produced by Apple's
toolchain, so the build has to happen on macOS (or on GitHub's macOS runners).
Everything else — the source, the project file, the signing-disabled build
settings — is already set up.

## Option A — GitHub Actions (no Mac needed)

The repo already contains `.github/workflows/release-ipa.yml`, which builds an
**unsigned** IPA with code signing disabled and attaches it to a release.

### A1. One command, if you hand over a token

`scripts/publish-and-build-ipa.sh` creates the repo (private), pushes `main`,
dispatches the workflow, waits for it, and drops the IPA in `dist/` at the repo
root:

```bash
GH_TOKEN=github_pat_xxx ./scripts/publish-and-build-ipa.sh your-user/chunitroller
```

The token needs these repository permissions:

| Scope | Why |
| --- | --- |
| **Contents: read & write** | push the commit |
| **Workflows: read & write** | the repo ships `.github/workflows/*` |
| **Actions: read & write** | dispatch the run, download the artifact |
| **Administration: read & write** | only used if the repo has to be created |

A fine-grained token scoped to a single repository is enough. The script never
echoes the token and writes nothing except `dist/`.

### A2. By hand

1. Push this folder to a GitHub repository (or fork
   `OWCramer/Brokenithm-SwiftUI` and copy these files over it). The workflows
   expect the Xcode project at the repo root.
2. Open **Actions → Release IPA → Run workflow** on `main`.
3. When the run finishes, download the `Chunitroller-<version>-unsigned.ipa`
   artifact from the run summary.

Publishing a GitHub release tagged `v1.1.2` does the same thing automatically and
attaches the IPA plus its `.sha256` to the release. Pushing a `v*` tag also
triggers the build.

This repository is already committed locally (`git log` shows the change), so
`git remote add origin <your repo>` followed by `git push -u origin main` is all
that is needed to get the workflow running.

## Option B — Local macOS build

Requires Xcode 16 or newer (the project targets iOS 18). Run the script from
the repo root.

```bash
./scripts/build-unsigned-ipa.sh          # uses MARKETING_VERSION from the project
./scripts/build-unsigned-ipa.sh 1.1.2    # or pass a version explicitly
```

The script writes `Chunitroller-<version>-unsigned.ipa` and its `.sha256`
at the repo root. It is the same command sequence the CI workflow uses:
`xcodebuild` with `CODE_SIGNING_ALLOWED=NO`, then zip the `.app` into
`Payload/`.

## Installing on the iPad

1. Copy the `.ipa` to the machine running your sideloading tool.
2. Install it with [Sideloadly](https://sideloadly.io),
   [AltStore](https://altstore.io) or iLoader on Linux, signing in with your own
   Apple ID. The IPA is unsigned on purpose; the sideloading tool does the
   signing.
3. On the iPad, open **Settings → General → VPN & Device Management** and trust
   your developer profile if iOS asks.
4. Free Apple IDs have to re-sign every 7 days; a paid developer account does not.

The bundle identifier is still `com.ocramer.brokenithm-swiftui`, so installing
this build replaces an existing Brokenithm install (TestFlight or App Store)
instead of sitting next to it. If you want both, change
`PRODUCT_BUNDLE_IDENTIFIER` in `brokenithm-swiftui.xcodeproj/project.pbxproj`
before building.

## Verifying it still talks to backflow

Nothing in the wire protocol changed, so no server-side update is needed:

- the app still listens on TCP **24864** and advertises `_brokenithm._tcp.`
- it still sends `WEL` on connect, `INP` (`41 49 4E 50` + 6 air + 32 slider bytes)
  for input, `FNC` for coin/card and `AIR` for the air toggle
- it still parses `cLED` feedback for the slider lighting

That is the same protocol backflow's `input.brokenithm` backend, slidershim,
Brokenithm-Evolved and the original Brokenithm server already speak.

## Slider LEDs on Linux

The white rectangle under a held tile is drawn by the app itself. Real slider
colours come from the game and reach the iPad as `cLED` frames, which means
segatools has to hand its LED data to backflow first. On Windows that happens
over the named pipe `\\.\pipe\chuni_led` through the Outflow bridge. On Linux
that pipe is a Wine-only object and needs a second process inside the prefix.

Serial output avoids the whole problem, because under Wine a COM port is just a
symlink in `~/.wine/dosdevices` and can point at a Unix PTY:

```
segatools -> COM5 -> /dev/pts/N -> socat -> /tmp/chuniio_rgb.sock -> backflow -> iPad
```

`scripts/led-bridge.sh` sets that up:

```bash
./scripts/led-bridge.sh -d     # start (creates /tmp/chuni_led_pty, links COM5)
./scripts/led-bridge.sh -k     # stop
```

It links `COM5` in both `~/.wine` and the game prefix
(`~/CHUNI/Chuni-Charewa2`), because the game does not run in the default prefix.
Override the game path with `GAME_PREFIX=/path/to/prefix` if yours differs.

and `segatools.ini` needs:

```ini
[led]
controllerLedOutputPipe=0
controllerLedOutputSerial=1
controllerLedOutputOpeNITHM=0
serialPort=COM5
serialBaud=921600
```

Wine rewrites `dosdevices/com*` back to `/dev/ttyS*` whenever it boots the
wineserver, and those nodes are `root:dialout`, so the port then fails to open
with "Access denied". The script therefore starts the wineserver first and only
then points `COM5` at the PTY. Start it before the game.

In the app, turn **Show Touch Indicators** off in Touch Settings to see only the
game's colours, or leave it on with **Solid Tile Highlight** for the original
white rectangles.

## What changed in this build

- New **Touch Settings** sheet in the top-right menu.
- **Air Input** toggle now lives in Touch Settings rather than the menu, above
  the **Air Height** slider (15–50 % of the board, default 33 %) that replaced
  the old Small/Normal/Large picker, plus an **Air Tile Outlines** toggle for the
  white border and a **Simple Air Input** toggle that collapses the six rows into
  one full-height tile.
- **Release Delay** (0–250 ms, 1 ms steps, default 40 ms) keeps a tile or air
  zone pressed briefly after the finger leaves it, so two fingers resting near a
  border cannot emit a burst of press/release packets.
- **Global tile sensitivity** slider (0–100 %, default 100 %) that sets every
  tile at once, with a **Set Tiles Individually** toggle directly beneath it that
  replaces the global slider with one slider per tile. Lower values shrink the
  band that can start a press, which removes accidental neighbour hits; a finger
  that already owns a tile keeps it, so slides still cross borders cleanly.
- Packets are only sent when the resulting state actually changes, instead of on
  every touch move.
- **Show Touch Indicators** (default on) in Touch Settings hides the white
  highlight a held tile paints, so the slider shows only the colours the game
  sends. **Solid Tile Highlight** restores the original look, where the whole
  tile becomes one white rectangle instead of only the touched LED slot.
- `cLED` frames are decoded as 32 slots of `[g, r, b]` and resynchronised when a
  frame arrives split, so game colours land on the right lane. The wire order per
  slot is `[b, r, g]`, which is why a serial frame of `(0, 255, 0)` shows red.
- The listener is no longer rebound on every restart. Recreating it while the old
  one still owned port 24864 failed, `try?` produced nil, and the app then showed
  **Not Connected** until it was relaunched. A dead listener is now replaced
  after a short delay instead, and a stale PC socket is dropped when a new one
  connects.
- Zones are released when the app goes to the background, so nothing sticks.
- The connection banner is gone; the status text only appears in the top centre
  while the PC is not connected.
- The menu icon is now three dots instead of a chevron, the grey divider under
  the header is gone, and hiding the air outlines draws a single white line
  between the air strip and the slider.
- The air tiles stay dark when tapped while the PC is disconnected, matching the
  ground slider, instead of flashing grey with no connection behind them.
- While disconnected the air outlines and the separator line are hidden too, so
  the board is one plain black surface, and the status text sits in the middle
  of the screen instead of the top bar.
- The app is now called **Chunitroller**, and the About sheet is no longer in
  the menu.

### 1.8

Turning **Air Input** off now hides the Air Height slider, the outlines toggle
and the Simple Air Input toggle, leaving just the switch.

### 1.7

The home-screen name is now **Chunitroller**, and the IPA is
`Chunitroller-<version>-unsigned.ipa`. The bundle ID is unchanged, so it still
replaces an existing install and keeps its saved settings.

### 1.6

Air outlines and the separator line now hide while disconnected, and the
"Not Connected" text moved to the centre of the screen.

### 1.5

Air tiles no longer light up on touch while disconnected, matching the ground
slider.

### 1.4

Air Input toggle moved into Touch Settings, three-dot menu icon, header divider
removed, white separator above the slider when air outlines are hidden, and the
global sensitivity slider now hides when per-tile sensitivity is on.

### 1.3

Simple Air Input toggle, connection glow removed in favour of a top-centre
"Not Connected" label, and the app renamed to Chuni Control (IPA is now
`Chunitroller-<version>-unsigned.ipa`).

### 1.2

Air height moved into Touch Settings as a slider, added the global sensitivity
slider with a per-tile disclosure toggle, added the air outline toggle, and
removed the stray row separator under the release delay slider.

### 1.1.2

The 1.1.1 build failed to compile: the release-delay `Slider` passed closures to
`minimumValueLabel:`/`maximumValueLabel:`, but that overload takes plain views.
It now uses the trailing-closure overload. `Tests/run-view-typecheck.sh`
typechecks every view against SwiftUI shims on Linux so this class of error is
caught before pushing a tag.

## Sideloading with iLoader

iLoader only installs an IPA; it does not compile one. So the order is:

1. Produce the unsigned IPA with Option A (GitHub Actions) or Option B (a Mac).
   Nothing on this Linux box can run `xcodebuild`.
2. In iLoader, sign in with your Apple ID, pick the IPA, and install it to the
   connected iPad. iLoader re-signs it with your development certificate and
   pushes it over USB.
3. Trust the developer profile on the iPad the first time you open the app.

If iLoader complains that the IPA has no `embedded.mobileprovision`, that is
expected for an unsigned build; it should still sign it. If it refuses, use the
same IPA in Sideloadly on any machine, which handles unsigned input directly.
