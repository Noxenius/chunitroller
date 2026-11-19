// Minimal Network.framework surface for typechecking on Linux.
@_exported import Foundation
@_exported import Observation

public enum NWEndpoint {
    public struct Port: RawRepresentable, Hashable, Sendable, ExpressibleByIntegerLiteral {
        public let rawValue: UInt16
        public init(rawValue: UInt16) { self.rawValue = rawValue }
        public init(integerLiteral value: UInt16) { self.rawValue = value }
    }
}

public final class NWListener {
    public struct Service {
        public init(type: String, domain: String? = nil, name: String? = nil) {}
    }
    public enum State: Equatable {
        case setup
        case waiting
        case ready
        case failed(NWError)
        case cancelled
    }
    public var service: Service?
    public var newConnectionHandler: ((NWConnection) -> Void)?
    public var stateUpdateHandler: ((State) -> Void)?
    public var state: State = .setup
    public init(using parameters: NWParameters, on port: NWEndpoint.Port) throws {}
    public func start(queue: DispatchQueue) {}
    public func cancel() {}
}

public final class NWConnection {
    public func start(queue: DispatchQueue) {}
    public func cancel() {}
    public func send(content: Data, completion: NWConnection.SendCompletion) {}
    public func send(content: [UInt8], completion: NWConnection.SendCompletion) {}
    public enum SendCompletion {
        case contentProcessed((NWError?) -> Void)
    }
    public func receive(
        minimumIncompleteLength: Int,
        maximumLength: Int,
        completion: @escaping (Data?, NWConnection.ContentContext?, Bool, NWError?) -> Void
    ) {}
    public final class ContentContext {}
}

public struct NWError: Error, Equatable {}

public struct NWParameters {
    public static var tcp: NWParameters { NWParameters() }
}
