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

    private enum Keys {
        static let releaseDelay = "touchReleaseDelayMs"
        static let laneSensitivity = "touchLaneSensitivity"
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
    }

    var releaseDelay: TimeInterval {
        releaseDelayMs / 1000
    }

    func sensitivity(for lane: Int) -> Double {
        guard laneSensitivity.indices.contains(lane) else { return 1 }
        return laneSensitivity[lane]
    }

    func setAllSensitivities(_ value: Double) {
        laneSensitivity = Array(
            repeating: min(max(value, 0), 1),
            count: Self.laneCount
        )
    }

    func reset() {
        releaseDelayMs = Self.defaultReleaseDelayMs
        setAllSensitivities(1)
        save()
    }

    func save() {
        defaults.set(releaseDelayMs, forKey: Keys.releaseDelay)
        defaults.set(laneSensitivity, forKey: Keys.laneSensitivity)
    }
}
