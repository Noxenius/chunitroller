//
//  TouchInputEngine.swift
//  brokenithm-swiftui
//
//  Turns raw spatial events into the 32-zone slider / 6-zone air packet the
//  Brokenithm protocol (and therefore backflow) expects.
//
//  Compared to the original one-shot translation this engine:
//   * presses a zone immediately, but releases it only after a configurable
//     delay, so fingers resting on neighbouring tiles no longer machine-gun
//     press/release packets at the PC,
//   * keeps a lane assigned to a finger while it stays inside that tile, which
//     stops boundary jitter from hopping between lanes,
//   * only emits a packet when the resulting state actually changes.
//

import Foundation
import SwiftUI
import Observation

struct TouchBoardLayout: Equatable {
    var laneWidth: CGFloat = 1
    var airHeight: CGFloat = 0
    var airBlockHeight: CGFloat = 1
    var airEnabled: Bool = false
    /// Collapse the six air rows into a single full-height tile.
    var simpleAir: Bool = false
}

@Observable
final class TouchInputEngine {
    static let sliderZoneCount = 32
    static let airZoneCount = 6
    static let laneCount = 16

    /// Visual air row (top to bottom) to protocol air zone.
    private static let airZoneOrder = [4, 5, 2, 3, 0, 1]

    /// 32 slider zones, protocol order. Only kept for parity with the original
    /// view hierarchy; SliderView renders from the LED array, so this is not
    /// observed and does not invalidate the view on every touch move.
    @ObservationIgnored private(set) var lanesTouching: [UInt8] = Array(repeating: 0, count: sliderZoneCount)

    /// 6 air zones, protocol order, used for the air strip highlight.
    private(set) var airTouching: [UInt8] = Array(repeating: 0, count: airZoneCount)

    @ObservationIgnored var onSend: (([UInt8], [UInt8]) -> Void)?

    // Pure input plumbing: never rendered, so keep it out of observation.
    @ObservationIgnored var layout = TouchBoardLayout()
    @ObservationIgnored var releaseDelay: TimeInterval = 0.04
    @ObservationIgnored var laneSensitivity: [Double] = Array(repeating: 1, count: laneCount)

    @ObservationIgnored private var sliderPressed = Array(repeating: false, count: sliderZoneCount)
    @ObservationIgnored private var sliderDeadline: [ContinuousClock.Instant?] = Array(repeating: nil, count: sliderZoneCount)
    @ObservationIgnored private var airPressed = Array(repeating: false, count: airZoneCount)
    @ObservationIgnored private var airDeadline: [ContinuousClock.Instant?] = Array(repeating: nil, count: airZoneCount)
    @ObservationIgnored private var eventLane: [SpatialEventCollection.Event.ID: Int] = [:]
    @ObservationIgnored private var flushTask: Task<Void, Never>?
    @ObservationIgnored private var scheduledDeadline: ContinuousClock.Instant?

    // MARK: - Configuration

    func configure(layout newLayout: TouchBoardLayout, settings: InputSettings) {
        let airWasEnabled = layout.airEnabled
        let previousDelay = releaseDelay
        layout = newLayout
        releaseDelay = settings.releaseDelay
        laneSensitivity = settings.laneSensitivity

        if airWasEnabled && !newLayout.airEnabled {
            apply(slider: [], air: [])
        } else if releaseDelay < previousDelay {
            // A shorter delay must not leave already scheduled releases late.
            let latest = ContinuousClock.now + .seconds(releaseDelay)
            for zone in 0..<Self.sliderZoneCount {
                if let deadline = sliderDeadline[zone], deadline > latest {
                    sliderDeadline[zone] = latest
                }
            }
            for zone in 0..<Self.airZoneCount {
                if let deadline = airDeadline[zone], deadline > latest {
                    airDeadline[zone] = latest
                }
            }
            scheduleFlush()
        }
    }

    // MARK: - Gesture input

    func handle(events: SpatialEventCollection) {
        var desiredSlider = Set<Int>()
        var desiredAir = Set<Int>()

        for event in events {
            guard event.phase == .active else {
                eventLane[event.id] = nil
                continue
            }

            let point = event.location
            if layout.airEnabled, point.y >= 0, point.y < layout.airHeight {
                eventLane[event.id] = nil
                if layout.simpleAir {
                    // One tile: any air contact presses every air zone, which is
                    // what a single full-width button means to the PC.
                    for zone in 0..<Self.airZoneCount {
                        desiredAir.insert(zone)
                    }
                } else {
                    let block = max(layout.airBlockHeight, 1)
                    let row = min(max(Int(point.y / block), 0), Self.airZoneCount - 1)
                    desiredAir.insert(Self.airZoneOrder[row])
                }
            } else if point.y < 0 {
                eventLane[event.id] = nil
            } else if let hit = laneHit(x: point.x, previous: eventLane[event.id]) {
                eventLane[event.id] = hit.lane
                for zone in zones(forLane: hit.lane, fraction: hit.fraction) {
                    desiredSlider.insert(zone)
                }
            } else {
                eventLane[event.id] = nil
            }
        }

        apply(slider: desiredSlider, air: desiredAir)
    }

    func handleEnded() {
        eventLane.removeAll()
        apply(slider: [], air: [])
    }

    func reset() {
        flushTask?.cancel()
        flushTask = nil
        scheduledDeadline = nil
        eventLane.removeAll()
        sliderPressed = Array(repeating: false, count: Self.sliderZoneCount)
        sliderDeadline = Array(repeating: nil, count: Self.sliderZoneCount)
        airPressed = Array(repeating: false, count: Self.airZoneCount)
        airDeadline = Array(repeating: nil, count: Self.airZoneCount)
        emit()
    }

    // MARK: - Hit testing

    private struct LaneHit {
        var lane: Int
        var fraction: CGFloat
    }

    /// Resolves a horizontal position to a lane and the position inside it.
    /// A finger that is already inside a lane keeps it until it fully crosses
    /// into the next one, which absorbs the jitter at tile boundaries. The
    /// per-tile sensitivity shrinks the band that can start a press, so a
    /// grazing touch on a border does not activate a tile by accident.
    private func laneHit(x: CGFloat, previous: Int?) -> LaneHit? {
        let width = max(layout.laneWidth, 1)
        let raw = min(max(x / width, 0), CGFloat(Self.laneCount))

        var lane = min(Int(floor(raw)), Self.laneCount - 1)
        if let previous, raw >= CGFloat(previous), raw < CGFloat(previous + 1) {
            lane = previous
        }
        let fraction = min(max(raw - CGFloat(lane), 0), 1)

        let sensitivity = clampSensitivity(laneSensitivity[safe: lane] ?? 1)
        // 100% accepts the whole tile, 0% only the middle half of it.
        let margin = (1 - sensitivity) * 0.25
        if fraction >= margin && fraction <= 1 - margin {
            return LaneHit(lane: lane, fraction: fraction)
        }

        // Inside the dead band. Keep the lane the finger already owns, which is
        // what lets a slide cross a border without dropping the zone.
        if previous != nil {
            return LaneHit(lane: lane, fraction: fraction)
        }
        return nil
    }

    /// Zone selection mirrors the original implementation so existing backflow
    /// remaps (which only wire up the even zones) keep behaving the same.
    /// Sensitivity scales the edge band that also presses the neighbouring
    /// zone, so a lower value means fewer phantom hits from a finger resting
    /// near a tile border.
    private func zones(forLane lane: Int, fraction: CGFloat) -> [Int] {
        let sensitivity = clampSensitivity(laneSensitivity[safe: lane] ?? 1)
        let edge = 0.25 * sensitivity
        let primary = lane * 2
        var zones = [primary]

        if edge > 0 {
            if fraction > 1 - edge {
                if !(primary >= 15) {
                    zones.append((lane + 1) * 2)
                }
            } else if fraction < edge {
                if !(primary <= 1) {
                    zones.append((lane - 1) * 2)
                }
            }
        }
        return zones.filter { $0 >= 0 && $0 < Self.sliderZoneCount }
    }

    private func clampSensitivity(_ value: Double) -> CGFloat {
        CGFloat(min(max(value, 0), 1))
    }

    // MARK: - Press / release state machine

    private func apply(slider desiredSlider: Set<Int>, air desiredAir: Set<Int>) {
        let now = ContinuousClock.now
        var changed = false

        for zone in 0..<Self.sliderZoneCount {
            if desiredSlider.contains(zone) {
                if !sliderPressed[zone] {
                    sliderPressed[zone] = true
                    changed = true
                }
                sliderDeadline[zone] = nil
            } else if sliderPressed[zone], sliderDeadline[zone] == nil {
                if releaseDelay <= 0 {
                    sliderPressed[zone] = false
                    changed = true
                } else {
                    sliderDeadline[zone] = now + .seconds(releaseDelay)
                }
            }
        }

        for zone in 0..<Self.airZoneCount {
            if desiredAir.contains(zone) {
                if !airPressed[zone] {
                    airPressed[zone] = true
                    changed = true
                }
                airDeadline[zone] = nil
            } else if airPressed[zone], airDeadline[zone] == nil {
                if releaseDelay <= 0 {
                    airPressed[zone] = false
                    changed = true
                } else {
                    airDeadline[zone] = now + .seconds(releaseDelay)
                }
            }
        }

        if changed {
            emit()
        }
        scheduleFlush()
    }

    private func flushExpired() {
        let now = ContinuousClock.now
        var changed = false

        for zone in 0..<Self.sliderZoneCount {
            guard let deadline = sliderDeadline[zone], deadline <= now else { continue }
            sliderDeadline[zone] = nil
            if sliderPressed[zone] {
                sliderPressed[zone] = false
                changed = true
            }
        }

        for zone in 0..<Self.airZoneCount {
            guard let deadline = airDeadline[zone], deadline <= now else { continue }
            airDeadline[zone] = nil
            if airPressed[zone] {
                airPressed[zone] = false
                changed = true
            }
        }

        if changed {
            emit()
        }
    }

    private var nextDeadline: ContinuousClock.Instant? {
        var earliest: ContinuousClock.Instant?
        for deadline in sliderDeadline {
            guard let deadline else { continue }
            if earliest == nil || deadline < earliest! { earliest = deadline }
        }
        for deadline in airDeadline {
            guard let deadline else { continue }
            if earliest == nil || deadline < earliest! { earliest = deadline }
        }
        return earliest
    }

    private func scheduleFlush() {
        guard let deadline = nextDeadline else { return }

        if flushTask != nil {
            // A sooner release may have appeared while we were sleeping on a
            // later one; restart the timer so it is not late.
            if let scheduled = scheduledDeadline, deadline < scheduled {
                flushTask?.cancel()
                flushTask = nil
                scheduledDeadline = nil
            } else {
                return
            }
        }

        scheduledDeadline = deadline
        flushTask = Task { @MainActor [weak self] in
            var pending: ContinuousClock.Instant? = deadline
            while let target = pending {
                let now = ContinuousClock.now
                if target > now {
                    try? await Task.sleep(until: target, clock: .continuous)
                }
                guard !Task.isCancelled, let engine = self else { return }
                engine.flushExpired()
                pending = engine.nextDeadline
                engine.scheduledDeadline = pending
            }
            guard let engine = self else { return }
            engine.flushTask = nil
            engine.scheduledDeadline = nil
        }
    }

    private func emit() {
        var lanes = [UInt8](repeating: 0, count: Self.sliderZoneCount)
        for zone in 0..<Self.sliderZoneCount where sliderPressed[zone] {
            lanes[zone] = 128
        }

        var air = [UInt8](repeating: 0, count: Self.airZoneCount)
        for zone in 0..<Self.airZoneCount where airPressed[zone] {
            air[zone] = 128
        }

        if lanesTouching != lanes {
            lanesTouching = lanes
        }
        if airTouching != air {
            airTouching = air
        }

        // The wire format is unchanged: 6 air bytes then the 32 slider zones,
        // with the slider array mirrored exactly like the original app.
        onSend?(Array(lanes.reversed()), air)
    }
}

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
