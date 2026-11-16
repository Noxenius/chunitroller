// Minimal Network.framework surface for typechecking on Linux.
@_exported import Foundation
@_exported import Observation

public final class NWListener {
    public struct Service {
        public init(type: String, domain: String? = nil, name: String? = nil) {}
    }
    public var service: Service?
    public var newConnectionHandler: ((NWConnection) -> Void)?
    public init(using parameters: NWParameters, on port: UInt16?) throws {}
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

public struct NWError: Error {}

public struct NWParameters {
    public static var tcp: NWParameters { NWParameters() }
}
