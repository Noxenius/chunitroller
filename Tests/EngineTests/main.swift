import Foundation
import SwiftUI

func makeEngine(delayMs: Double, sensitivity: Double = 1) -> TouchInputEngine {
    let settings = InputSettings(defaults: UserDefaults(suiteName: "test-\(UUID().uuidString)")!)
    settings.releaseDelayMs = delayMs
    settings.setAllSensitivities(sensitivity)
    let engine = TouchInputEngine()
    engine.configure(
        layout: TouchBoardLayout(laneWidth: 10, airHeight: 30, airBlockHeight: 5, airEnabled: true),
        settings: settings
    )
    return engine
}

func event(_ id: Int, _ x: CGFloat, _ y: CGFloat, phase: SpatialEventCollection.Event.Phase = .active) -> SpatialEventCollection.Event {
    .init(id: .init(raw: id), phase: phase, location: CGPoint(x: x, y: y))
}

/// The engine flushes deferred releases from a main-actor task, so the test
/// harness has to pump the main run loop the same way an app does.
func pump(_ seconds: TimeInterval) {
    RunLoop.current.run(until: Date().addingTimeInterval(seconds))
}

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if condition {
        print("ok   \(message)")
    } else {
        failures += 1
        print("FAIL \(message)")
    }
}

// 1. A single tap presses immediately and releases after the delay.
do {
    let engine = makeEngine(delayMs: 40)
    var packets: [(lanes: [UInt8], air: [UInt8])] = []
    engine.onSend = { packets.append(($0, $1)) }

    engine.handle(events: SpatialEventCollection([event(1, 5, 100)]))
    check(packets.count == 1, "tap emits one packet immediately")
    check(packets.last!.lanes.contains(128), "tap presses a slider zone")

    engine.handleEnded()
    check(packets.count == 1, "release is deferred, not sent immediately")

    pump(0.12)
    check(packets.count == 2, "deferred release is flushed")
    check(!packets.last!.lanes.contains(128), "release clears every zone")
}

// 2. Jitter around a tile border with two fingers must not flood the PC.
do {
    let engine = makeEngine(delayMs: 40)
    var packets = 0
    engine.onSend = { _, _ in packets += 1 }

    // Two fingers resting near the border between lane 3 and lane 4, wobbling.
    for step in 0..<200 {
        let wobble = CGFloat(step % 2 == 0 ? 39.6 : 40.4)
        engine.handle(events: SpatialEventCollection([
            event(1, wobble, 100),
            event(2, wobble + 10.2, 100),
        ]))
    }
    check(packets <= 3, "jitter produces at most a couple of packets (got \(packets))")
}

// 3. Releasing and re-pressing inside the delay window keeps the zone held.
do {
    let engine = makeEngine(delayMs: 60)
    var packets: [(lanes: [UInt8], air: [UInt8])] = []
    engine.onSend = { packets.append(($0, $1)) }

    engine.handle(events: SpatialEventCollection([event(1, 5, 100)]))
    let pressed = packets.count
    for _ in 0..<10 {
        engine.handle(events: SpatialEventCollection([event(1, 5, 100, phase: .ended)]))
        engine.handle(events: SpatialEventCollection([event(1, 5, 100)]))
        pump(0.005)
    }
    check(packets.count == pressed, "re-press inside the window emits nothing new")
    check(packets.last!.lanes.contains(128), "zone stays pressed")
    engine.handleEnded()
    pump(0.15)
    check(!packets.last!.lanes.contains(128), "zone releases once fingers are gone")
}

// 4. Air zones still work and release on the same delay.
do {
    let engine = makeEngine(delayMs: 20)
    var last: (lanes: [UInt8], air: [UInt8])?
    engine.onSend = { last = ($0, $1) }

    engine.handle(events: SpatialEventCollection([event(1, 5, 2)]))
    check(last?.air[4] == 128, "top air row maps to air zone 4")
    engine.handleEnded()
    pump(0.1)
    check(last?.air.allSatisfy { $0 == 0 } == true, "air zone releases")
}

// 5. Zero delay keeps the original instant-release behaviour.
do {
    let engine = makeEngine(delayMs: 0)
    var packets = 0
    engine.onSend = { _, _ in packets += 1 }
    engine.handle(events: SpatialEventCollection([event(1, 5, 100)]))
    engine.handleEnded()
    check(packets == 2, "zero delay releases immediately")
}

// 6. Sensitivity shrinks the band that can start a press.
do {
    let full = makeEngine(delayMs: 0, sensitivity: 1)
    var last: (lanes: [UInt8], air: [UInt8])?
    full.onSend = { last = ($0, $1) }
    // Near the right edge of lane 0: with full sensitivity this also presses
    // zone 2 (lane 1), exactly like the original app.
    full.handle(events: SpatialEventCollection([event(1, 9.9, 100)]))
    let edgeZones = last!.lanes.enumerated().filter { $0.element == 128 }.map { $0.offset }.sorted()
    check(edgeZones == [29, 31], "sensitivity 100% keeps the neighbour edge band (got \(edgeZones))")

    let strict = makeEngine(delayMs: 0, sensitivity: 0)
    last = nil
    strict.onSend = { last = ($0, $1) }
    strict.handle(events: SpatialEventCollection([event(1, 9.9, 100)]))
    let deadBand = (last?.lanes ?? []).enumerated().filter { $0.element == 128 }.map { $0.offset }
    check(deadBand.isEmpty, "sensitivity 0% ignores a graze on the tile border (got \(deadBand))")

    strict.handle(events: SpatialEventCollection([event(1, 5, 100)]))
    let centre = last!.lanes.enumerated().filter { $0.element == 128 }.map { $0.offset }
    check(centre == [31], "sensitivity 0% still activates from the middle (got \(centre))")
}

// 8. A slide across a border keeps the zone held even with reduced sensitivity.
do {
    let engine = makeEngine(delayMs: 0, sensitivity: 0)
    var last: (lanes: [UInt8], air: [UInt8])?
    engine.onSend = { last = ($0, $1) }
    engine.handle(events: SpatialEventCollection([event(1, 5, 100)]))
    // Move into the dead band at the very edge of lane 0.
    engine.handle(events: SpatialEventCollection([event(1, 9.95, 100)]))
    check(last!.lanes[31] == 128, "slide into the dead band keeps the owned zone")
    engine.handle(events: SpatialEventCollection([event(1, 10.5, 100)]))
    check(last!.lanes[29] == 128 && last!.lanes[31] == 0, "slide crosses into the next zone")
}

// 7. Settings round-trip through UserDefaults.
do {
    let suite = "test-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    let settings = InputSettings(defaults: defaults)
    check(settings.releaseDelayMs == InputSettings.defaultReleaseDelayMs, "default delay")
    settings.releaseDelayMs = 120
    settings.laneSensitivity[3] = 0.25
    settings.save()

    let reloaded = InputSettings(defaults: defaults)
    check(reloaded.releaseDelayMs == 120, "delay persists")
    check(abs(reloaded.laneSensitivity[3] - 0.25) < 0.0001, "per tile sensitivity persists")
    check(reloaded.laneSensitivity[0] == 1, "other tiles keep their value")
}

// 9. The global slider writes every tile at once.
do {
    let settings = InputSettings(defaults: UserDefaults(suiteName: "test-\(UUID().uuidString)")!)
    check(settings.globalSensitivity == 1, "global sensitivity defaults to 100%")
    settings.globalSensitivity = 0.4
    check(settings.laneSensitivity.allSatisfy { abs($0 - 0.4) < 0.0001 }, "global slider sets every tile")
    check(abs(settings.globalSensitivity - 0.4) < 0.0001, "global slider reads back the shared value")

    settings.setSensitivity(0.9, for: 5)
    check(abs(settings.laneSensitivity[5] - 0.9) < 0.0001, "one tile can be overridden")
    let expectedMean = (Double(InputSettings.laneCount - 1) * 0.4 + 0.9) / Double(InputSettings.laneCount)
    check(abs(settings.globalSensitivity - expectedMean) < 0.0001, "global value averages the tiles")

    settings.globalSensitivity = 2
    check(settings.laneSensitivity.allSatisfy { $0 == 1 }, "global slider clamps above 100%")
    settings.globalSensitivity = -1
    check(settings.laneSensitivity.allSatisfy { $0 == 0 }, "global slider clamps below 0%")
}

// 10. Air height, outlines and the per tile toggle persist.
do {
    let suite = "test-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    let settings = InputSettings(defaults: defaults)
    check(abs(settings.airHeightFraction - InputSettings.defaultAirHeightFraction) < 0.0001, "default air height")
    check(settings.showAirOutlines, "air outlines default on")
    check(!settings.showPerTileSensitivity, "per tile sliders default off")

    settings.airHeightFraction = 0.42
    settings.showAirOutlines = false
    settings.simpleAir = true
    settings.showPerTileSensitivity = true
    settings.save()

    let reloaded = InputSettings(defaults: defaults)
    check(abs(reloaded.airHeightFraction - 0.42) < 0.0001, "air height persists")
    check(!reloaded.showAirOutlines, "air outline toggle persists")
    check(reloaded.simpleAir, "simple air toggle persists")
    check(reloaded.showPerTileSensitivity, "per tile toggle persists")

    reloaded.airHeightFraction = 5
    check(reloaded.airHeightFraction == InputSettings.maxAirHeightFraction, "air height clamps high")
    reloaded.airHeightFraction = 0
    check(reloaded.airHeightFraction == InputSettings.minAirHeightFraction, "air height clamps low")

    reloaded.reset()
    check(reloaded.showAirOutlines, "reset restores outlines")
    check(!reloaded.simpleAir, "reset restores the six row air strip")
    check(!reloaded.showPerTileSensitivity, "reset collapses the per tile sliders")
    check(reloaded.globalSensitivity == 1, "reset restores full sensitivity")
}

// 10b. Touch indicator toggles default on/off, persist and reset.
do {
    let suite = "test-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    let settings = InputSettings(defaults: defaults)
    check(settings.showTouchIndicators, "touch indicators default on")
    check(!settings.solidTouchIndicators, "solid highlight defaults off")

    settings.showTouchIndicators = false
    settings.solidTouchIndicators = true
    settings.save()

    let reloaded = InputSettings(defaults: defaults)
    check(!reloaded.showTouchIndicators, "indicator toggle persists")
    check(reloaded.solidTouchIndicators, "solid highlight persists")

    reloaded.reset()
    check(reloaded.showTouchIndicators, "reset restores touch indicators")
    check(!reloaded.solidTouchIndicators, "reset restores per slot highlight")
}

// 11. Simple air collapses the six rows into one tile that presses every zone.
do {
    let settings = InputSettings(defaults: UserDefaults(suiteName: "test-\(UUID().uuidString)")!)
    settings.releaseDelayMs = 0
    settings.simpleAir = true
    let engine = TouchInputEngine()
    engine.configure(
        layout: TouchBoardLayout(
            laneWidth: 10,
            airHeight: 30,
            airBlockHeight: 5,
            airEnabled: true,
            simpleAir: true
        ),
        settings: settings
    )
    var last: (lanes: [UInt8], air: [UInt8])?
    engine.onSend = { last = ($0, $1) }

    // Anywhere in the air strip, not just the top row.
    engine.handle(events: SpatialEventCollection([event(1, 5, 25)]))
    check(last?.air.allSatisfy { $0 == 128 } == true, "simple air presses every air zone")
    check(last?.lanes.allSatisfy { $0 == 0 } == true, "simple air does not touch the slider")

    engine.handleEnded()
    check(last?.air.allSatisfy { $0 == 0 } == true, "simple air releases")

    // The slider below the strip still works.
    engine.handle(events: SpatialEventCollection([event(1, 5, 100)]))
    check(last?.lanes.contains(128) == true, "slider still works with simple air")
    engine.handleEnded()

    // And the six row layout is unaffected when the flag is off.
    let six = makeEngine(delayMs: 0)
    var sixLast: (lanes: [UInt8], air: [UInt8])?
    six.onSend = { sixLast = ($0, $1) }
    six.handle(events: SpatialEventCollection([event(1, 5, 25)]))
    let pressed = (sixLast?.air ?? []).filter { $0 == 128 }.count
    check(pressed == 1, "six row air still presses one zone (got \(pressed))")
}

print(failures == 0 ? "ALL CHECKS PASSED" : "\(failures) CHECK(S) FAILED")
exit(failures == 0 ? 0 : 1)
