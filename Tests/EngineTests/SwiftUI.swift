// Minimal SwiftUI shim so the input engine can be type-checked and exercised
// on Linux. Only the pieces TouchInputEngine/InputSettings actually touch.
@_exported import Foundation

public struct SpatialEventCollection: Equatable {
    public struct Event: Equatable {
        public struct ID: Hashable, Sendable {
            public let raw: Int
            public init(raw: Int) { self.raw = raw }
        }

        public enum Phase: Equatable, Sendable {
            case active
            case ended
            case cancelled
        }

        public var id: ID
        public var phase: Phase
        public var location: CGPoint

        public init(id: ID, phase: Phase, location: CGPoint) {
            self.id = id
            self.phase = phase
            self.location = location
        }
    }

    public var events: [Event]

    public init(_ events: [Event]) {
        self.events = events
    }

    public func makeIterator() -> IndexingIterator<[Event]> {
        events.makeIterator()
    }
}

extension SpatialEventCollection: Sequence {}
