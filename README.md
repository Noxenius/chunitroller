# Chunitroller

The iPad side of a CHUNITHM controller. Your screen becomes the 32-cell slider
board plus six air rows, and the input goes to the PC over TCP.

> **Fair warning:** this was vibe-coded. I built most of it by prompting an AI
> assistant and then poking at it until it worked. It's a hobby project, so
> expect a rough edge or two — but it plays.

I forked this from [OWCramer's Brokenithm-SwiftUI](https://github.com/OWCramer/Brokenithm-SwiftUI)
and added the things I kept wanting while playing: per-tile sensitivity, a small
release delay so a finger resting on a border doesn't spam press/release packets,
a movable air height, and a simplified single-row air mode. If you'd rather not
use an iPad, the webcam version of the same idea lives in
[aircam](https://github.com/Noxenius/aircam).

## What it talks to

The wire protocol is unchanged, so nothing on the PC side needs updating:

- listens on TCP **24864** and advertises `_brokenithm._tcp.`
- sends `WEL` on connect
- sends `INP` for input (`41 49 4E 50` + 6 air bytes + 32 slider bytes)
- sends `FNC` for coin/card and `AIR` for the air toggle
- parses `cLED` frames coming back for the slider lights

That's the same language backflow's `input.brokenithm` backend, slidershim,
Brokenithm-Evolved and the original Brokenithm server already speak.

## The bits you can tweak

There's a **Touch Settings** sheet in the top-right menu:

- **Air Input**, an **Air Height** slider (15–50% of the board, default 33%),
  **Air Tile Outlines**, and **Simple Air Input**, which collapses the six air
  rows into one full-height tile
- **Release Delay** (0–250 ms, default 40 ms) — useful if a finger sitting on a
  tile edge keeps flickering between zones
- **Global tile sensitivity** (0–100%), plus **Set Tiles Individually** when one
  or two cells need their own value

Packets only go out when something actually changes, and zones are released when
the app goes into the background, so you don't come back to a stuck input.

## Building it

You'll need a Mac with Xcode 16 or newer. Open `brokenithm-swiftui.xcodeproj`
(scheme `brokenithm-swiftui`, bundle id `com.ocramer.brokenithm-swiftui`,
iOS 18) and hit build, or use the script:

```bash
./scripts/build-unsigned-ipa.sh          # unsigned IPA + .sha256 in this folder
./scripts/build-unsigned-ipa.sh 1.1.2    # explicit version
```

[INSTALL.md](INSTALL.md) has the full walkthrough, including the GitHub Actions
route and sideloading with iLoader. The *What changed in this build* section at
the bottom of that file is the version history.

## Checks you can run on Linux

`swiftc` on its own is enough to exercise the input engine and typecheck the
views:

```bash
SWIFTC=/path/to/swiftc ./Tests/run-engine-tests.sh
./Tests/run-view-typecheck.sh
```

The view typecheck exists because a bad `Slider` overload once shipped in 1.1.1
and only failed on the macOS runner.

## Slider LEDs on Linux

The real slider colours come from the game as `cLED` frames. segatools sends
those to `\\.\pipe\chuni_led`, which on Linux needs the Outflow bridge inside the
Wine prefix. A serial setup is easier, since a Wine COM port is just a symlink to
a Unix device. `scripts/led-bridge.sh` points `COM5` at a PTY and forwards it to
backflow:

```bash
./scripts/led-bridge.sh -d     # start, then launch the game
./scripts/led-bridge.sh -k     # stop
```

It links `COM5` in both `~/.wine` and the game prefix so the game's own
`dosdevices` points at the PTY too. [INSTALL.md](INSTALL.md#slider-leds-on-linux)
has the matching `segatools.ini` settings and the `dosdevices` caveat.
