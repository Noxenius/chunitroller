# Chunitroller (iPad app)

The iPad side of the controller: a touch board plus six air rows that stream
input to a PC-side CHUNITHM adapter over TCP.

This is a fork of [OWCramer/Brokenithm-SwiftUI](https://github.com/OWCramer/Brokenithm-SwiftUI)
with per-tile sensitivity, a release delay, a movable air height and a toggleable
simplified single-row air mode. The webcam half of the same idea lives in
[`Noxenius/aircam`](https://github.com/Noxenius/aircam).

## What it sends

Nothing in the wire protocol changed, so no server-side update is needed:

- listens on TCP **24864** and advertises `_brokenithm._tcp.`
- sends `WEL` on connect
- sends `INP` (`41 49 4E 50` + 6 air bytes + 32 slider bytes) for input
- sends `FNC` for coin/card and `AIR` for the air toggle
- parses `cLED` feedback for the slider lighting

That is what backflow's `input.brokenithm` backend, slidershim,
Brokenithm-Evolved and the original Brokenithm server already speak.

## Features

- **Touch Settings** sheet in the top-right menu.
- **Air Input** toggle, **Air Height** slider (15–50 % of the board, default
  33 %), **Air Tile Outlines** and **Simple Air Input** (six rows collapse into
  one full-height tile).
- **Release Delay** (0–250 ms, default 40 ms) so a finger resting on a border
  cannot emit a burst of press/release packets.
- **Global tile sensitivity** (0–100 %, default 100 %) with **Set Tiles
  Individually** for one slider per tile.
- Packets are only sent when the state actually changes, and zones are released
  when the app goes to the background.

## Build

The project is `brokenithm-swiftui.xcodeproj`, scheme `brokenithm-swiftui`,
bundle id `com.ocramer.brokenithm-swiftui`, iOS 18. It needs macOS with Xcode 16
or newer; the GitHub workflows in [`.github/workflows`](.github/workflows) build it
on macOS runners.

```bash
./scripts/build-unsigned-ipa.sh          # unsigned IPA + .sha256 in this folder
./scripts/build-unsigned-ipa.sh 1.1.2    # explicit version
```

Full instructions, including the Actions-only route and sideloading with
iLoader, are in [`INSTALL.md`](INSTALL.md).

## Checks that run on Linux

`swiftc` alone is enough to exercise the input logic and the view layer:

```bash
SWIFTC=/path/to/swiftc ./Tests/run-engine-tests.sh     # touch engine behaviour
./Tests/run-view-typecheck.sh                          # every view, against shims
```

The view typecheck exists because a bad `Slider` overload shipped in 1.1.1 and
only failed on the macOS runner.

## Slider LEDs on Linux

Real slider colours come from the game as `cLED` frames. segatools emits them on
`\\.\pipe\chuni_led`, which on Linux needs the Outflow bridge inside the Wine
prefix; serial output is simpler because a Wine COM port is just a symlink to a
Unix device. `scripts/led-bridge.sh` wires `COM5` to a PTY and forwards it to
backflow:

```bash
./scripts/led-bridge.sh -d     # start, then launch the game
./scripts/led-bridge.sh -k     # stop
```

It links `COM5` in both `~/.wine` and the game prefix, so the game's own
`dosdevices` points at the PTY too.

See [INSTALL.md](INSTALL.md#slider-leds-on-linux) for the matching `segatools.ini`
settings and the Wine `dosdevices` caveat.

## Version history

See the *What changed in this build* section of [`INSTALL.md`](INSTALL.md).
