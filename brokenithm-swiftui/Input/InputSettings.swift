//
//  InputSettings.swift
//  brokenithm-swiftui
//
//  User tunable touch behaviour. Persisted in UserDefaults so the values
//  survive relaunches and are shared by every board layout.
//

import Foundation
import Observation

@Observable
final class InputSettings {
    static let laneCount = 16
    static let defaultReleaseDelayMs: Double = 40
    static let maxReleaseDelayMs: Double = 250

    /// Fraction of the board height taken by the air strip. The old build had
    /// three fixed options (Small 1/4.5, Normal 1/3, Large 1/2); the slider
    /// covers the same range continuously.
    static let minAirHeightFraction: Double = 0.15
    static let maxAirHeightFraction: Double = 0.5
    static let defaultAirHeightFraction: Double = 1.0 / 3.0

    private enum Keys {
        static let releaseDelay = "touchReleaseDelayMs"
        static let laneSensitivity = "touchLaneSensitivity"
        static let airHeightFraction = "touchAirHeightFraction"
        static let airOutlines = "touchAirOutlines"
        static let simpleAir = "touchSimpleAir"
        static let showPerTileSensitivity = "touchShowPerTileSensitivity"
        static let showTouchIndicators = "touchShowIndicators"
        static let solidTouchIndicators = "touchSolidIndicators"
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// How long a lane stays pressed after the last finger leaves it, in milliseconds.
    /// This is what stops two fingers on neighbouring tiles from machine-gunning
    /// press/release packets at the PC.
    var releaseDelayMs: Double

    /// Per lane activation sensitivity, 0...1. 1 keeps the original behaviour
    /// (the whole tile plus the shared edge band), lower values require the
    /// finger to be closer to the middle of the tile.
    var laneSensitivity: [Double]

    /// Master sensitivity slider. Reading it gives the mean of the per tile
    /// values, writing it applies one value to every tile.
    var globalSensitivity: Double {
        get {
            guard !laneSensitivity.isEmpty else { return 1 }
            return laneSensitivity.reduce(0, +) / Double(laneSensitivity.count)
        }
        set {
            let clamped = min(max(newValue, 0), 1)
            laneSensitivity = Array(repeating: clamped, count: Self.laneCount)
        }
    }

    /// Height of the air strip as a fraction of the board height.
    var airHeightFraction: Double {
        didSet {
            let clamped = min(
                max(airHeightFraction, Self.minAirHeightFraction),
                Self.maxAirHeightFraction
            )
            if clamped != airHeightFraction {
                airHeightFraction = clamped
            }
        }
    }

    /// Whether the air zones draw their white outline.
    var showAirOutlines: Bool

    /// Collapse the six air rows into one full-height tile.
    var simpleAir: Bool

    /// Whether Touch Settings lists one slider per tile.
    var showPerTileSensitivity: Bool

    /// Whether a touched lane is highlighted in white at all. Off leaves the
    /// slider showing only the colours the game sends.
    var showTouchIndicators: Bool

    /// Draw the touch highlight as one solid rectangle per tile, the way the
    /// original app did, instead of the per-zone LED slots.
    var solidTouchIndicators: Bool

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedDelay = (defaults.object(forKey: Keys.releaseDelay) as? NSNumber)?.doubleValue
        self.releaseDelayMs = min(
            max(storedDelay ?? Self.defaultReleaseDelayMs, 0),
            Self.maxReleaseDelayMs
        )

        if let stored = defaults.array(forKey: Keys.laneSensitivity) as? [NSNumber],
           stored.count == Self.laneCount {
            self.laneSensitivity = stored.map { min(max($0.doubleValue, 0), 1) }
        } else {
            self.laneSensitivity = Array(repeating: 1, count: Self.laneCount)
        }

        let storedAirHeight = (defaults.object(forKey: Keys.airHeightFraction) as? NSNumber)?.doubleValue
        self.airHeightFraction = min(
            max(storedAirHeight ?? Self.defaultAirHeightFraction, Self.minAirHeightFraction),
            Self.maxAirHeightFraction
        )

        self.showAirOutlines = (defaults.object(forKey: Keys.airOutlines) as? NSNumber)?.boolValue ?? true
        self.simpleAir = (defaults.object(forKey: Keys.simpleAir) as? NSNumber)?.boolValue ?? false
        self.showPerTileSensitivity =
            (defaults.object(forKey: Keys.showPerTileSensitivity) as? NSNumber)?.boolValue ?? false
        self.showTouchIndicators =
            (defaults.object(forKey: Keys.showTouchIndicators) as? NSNumber)?.boolValue ?? true
        self.solidTouchIndicators =
            (defaults.object(forKey: Keys.solidTouchIndicators) as? NSNumber)?.boolValue ?? false
    }

    var releaseDelay: TimeInterval {
        releaseDelayMs / 1000
    }

    func sensitivity(for lane: Int) -> Double {
        guard laneSensitivity.indices.contains(lane) else { return 1 }
        return laneSensitivity[lane]
    }

    func setSensitivity(_ value: Double, for lane: Int) {
        guard laneSensitivity.indices.contains(lane) else { return }
        laneSensitivity[lane] = min(max(value, 0), 1)
    }

    func setAllSensitivities(_ value: Double) {
        globalSensitivity = min(max(value, 0), 1)
    }

    func reset() {
        releaseDelayMs = Self.defaultReleaseDelayMs
        setAllSensitivities(1)
        airHeightFraction = Self.defaultAirHeightFraction
        showAirOutlines = true
        simpleAir = false
        showPerTileSensitivity = false
        showTouchIndicators = true
        solidTouchIndicators = false
        save()
    }

    func save() {
        defaults.set(releaseDelayMs, forKey: Keys.releaseDelay)
        defaults.set(laneSensitivity, forKey: Keys.laneSensitivity)
        defaults.set(airHeightFraction, forKey: Keys.airHeightFraction)
        defaults.set(showAirOutlines, forKey: Keys.airOutlines)
        defaults.set(simpleAir, forKey: Keys.simpleAir)
        defaults.set(showPerTileSensitivity, forKey: Keys.showPerTileSensitivity)
        defaults.set(showTouchIndicators, forKey: Keys.showTouchIndicators)
        defaults.set(solidTouchIndicators, forKey: Keys.solidTouchIndicators)
    }
}
