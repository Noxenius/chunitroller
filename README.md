# Chunitroller
Chunihm-controller, you get it

The iPad side of a CHUNITHM air-note controller. Your screen becomes the
32-cell slider board plus six air rows, and the game sees the input over TCP.

> **Heads up:** this was vibe-coded. I wrote most of it by prompting an AI
> assistant and then tweaking it until it worked. It's a hobby project, so
> expect the odd rough edge — but it works.

This is a fork of [OWCramer's Brokenithm-SwiftUI](https://github.com/OWCramer/Brokenithm-SwiftUI)
with per-tile sensitivity, a release delay, a movable air height and a simplified
single-row air mode. Its companion is [aircam](https://github.com/Noxenius/aircam):
the same six air rows, captured with a webcam instead of an iPad.

## What it interacts with

The wire protocol is unchanged, so nothing on the PC side needs updating:

- listens on TCP **24864** and advertises `_brokenithm._tcp.`
- sends `WEL` on connect
- sends `INP` for input (`41 49 4E 50` + 6 air bytes + 32 slider bytes)
- sends `FNC` for coin/card and `AIR` for the air toggle
- parses `cLED` frames coming back for the slider lights

That's the same language backflow's `input.brokenithm` backend, slidershim,
Brokenithm-Evolved and the original Brokenithm server already speak. The air
rows are the same six aircam plays, just sent as bytes instead of held keys.

## The bits you can tweak

There's a **Touch Settings** sheet in the top-right menu:

- **Air Input**, **Air Height** (15–50% of the board, default 33%), **Air Tile
  Outlines** and **Simple Air Input** (one full-height tile)
- **Release Delay** (0–250 ms, default 40 ms)
- **Global tile sensitivity** (0–100%) and **Set Tiles Individually**

Packets only go out when something changes.

## Building it

You'll need a Mac with Xcode 16 or newer. Open `brokenithm-swiftui.xcodeproj`
(scheme `brokenithm-swiftui`, bundle id `com.ocramer.brokenithm-swiftui`,
iOS 18) and hit build, or use the script:

```bash
./scripts/build-unsigned-ipa.sh          # unsigned IPA + .sha256 in this folder
./scripts/build-unsigned-ipa.sh 1.1.2    # explicit version
```

[INSTALL.md](INSTALL.md) covers the GitHub Actions route, sideloading with
iLoader and the version history.

## Development

The Swift code lives in `brokenithm-swiftui/`. `swiftc` alone is enough for the
engine tests and the view typecheck:

```bash
SWIFTC=/path/to/swiftc ./Tests/run-engine-tests.sh
./Tests/run-view-typecheck.sh
```

## Slider LEDs on Linux

Slider colours come from the game as `cLED` frames. On Linux the simplest route
is a serial bridge: `scripts/led-bridge.sh` connects `COM5` to a PTY and forwards
it to backflow.

```bash
./scripts/led-bridge.sh -d     # start, then launch the game
./scripts/led-bridge.sh -k     # stop
```

[INSTALL.md](INSTALL.md#slider-leds-on-linux) has the `segatools.ini` settings
and the Wine `dosdevices` caveat.
