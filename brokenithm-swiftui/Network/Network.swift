//
//  Network.swift
//  brokenithm-swiftui
//
//  Created by Owen Cramer on 8/30/24.
//

import Foundation
import Network

@Observable
class Listener {
    init() throws {
        self.listener = try NWListener(using: .tcp, on: 24864)
    }

    var listener: NWListener
    var status = "Not Connected"
    var connection: NWConnection?
    /// 32 slider slots in display order (left to right), 3 bytes each.
    var ledArray: [UInt8] = Array(repeating: 0, count: 96)
    /// Bytes of a `cLED` frame that have arrived but not completed a frame yet.
    /// Receive plumbing only, so it stays out of observation.
    @ObservationIgnored private var ledBuffer: [UInt8] = []
    private static let ledFrameSize = 4 + 96

    func start() {
        self.listener.service = .init(type: "_brokenithm._tcp.")
        self.listener.newConnectionHandler = { conn in
            self.connection = conn
            conn.start(queue: .main)
            self.didAccept()
        }
        self.listener.start(queue: .main)
    }
    
    func restart() throws {
        if self.connection == nil { return }
        self.ledArray = Array(repeating: 0, count: 96)
        self.ledBuffer.removeAll()
        self.connection?.cancel()
        self.status = "Not Connected"
        self.listener = try NWListener(using: .tcp, on: 24864)
        self.start()
    }
    
    func didAccept() {
        self.sendInitialMessage()
        self.status = "Connected"
        self.recieveLED()
    }
    
    func sendInitialMessage() {
        if self.connection == nil { return }
        let byteArray: [UInt8] = [3, 87, 69, 76]
        self.connection!.send(content: byteArray, completion: .contentProcessed { error in
            if let sad = error {
                print("sender: send failed, error: \(sad)")
                return
            }
        })
    }
    
    func insertCoin() {
        if self.connection == nil { return }
        let byteArray: [UInt8] = [4, 70, 78, 67, 1]
        self.connection!.send(content: byteArray, completion: .contentProcessed { error in
            if let sad = error {
                print("sender: send failed, error: \(sad)")
                return
            }
        })
    }
    
    func tapCard() {
        if self.connection == nil { return }
        let byteArray: [UInt8] = [4, 70, 78, 67, 2]
        self.connection!.send(content: byteArray, completion: .contentProcessed { error in
            if let sad = error {
                print("sender: send failed, error: \(sad)")
                return
            }
        })
    }
    
    func enableAir(enabled: Bool) {
        if self.connection == nil { return }
        let byteArray: [UInt8] = [4, 65, 73, 82, enabled ? 1 : 0]
        self.connection!.send(content: byteArray, completion: .contentProcessed { error in
            if let sad = error {
                print("sender: send failed, error: \(sad)")
                return
            }
        })
    }
    
    func sendInput(arrayLane: [UInt8], arrayAir: [UInt8]) {
        if self.connection == nil { return }
        let byteArray: [UInt8] = [41, 73, 78, 80]
        let arrayToSend = byteArray + arrayAir + arrayLane
        self.connection!.send(content: arrayToSend, completion: .contentProcessed { error in
            if let sad = error {
                print("sender: send failed, error: \(sad)")
                return
            }
        })
    }
    
    func recieveLED() {
        if self.connection == nil { return }
        self.connection?.receive(minimumIncompleteLength: 1, maximumLength: 1024, completion: { data, _, isComplete, error in
            if let sad = error {
                print(sad)
            }
            if isComplete {
                try? self.restart()
                return
            }
            if let data, !data.isEmpty {
                self.appendLED(data)
            }
            self.recieveLED()
        })
    }

    /// Accumulates stream bytes and decodes every complete `cLED` frame.
    ///
    /// A frame is `[99, 'L', 'E', 'D']` followed by 96 payload bytes: 32 slots in
    /// reverse display order, each BRG. The payload is reversed back into display
    /// order and stored as `[g, r, b]` per slot, which is what `SliderView` reads.
    private func appendLED(_ data: Data) {
        ledBuffer.append(contentsOf: data)

        while ledBuffer.count >= Self.ledFrameSize {
            guard ledBuffer[0] == 99, ledBuffer[1] == 76, ledBuffer[2] == 69, ledBuffer[3] == 68 else {
                // Lost sync: drop one byte and rescan for the header.
                ledBuffer.removeFirst()
                continue
            }

            let payload = ledBuffer[4..<Self.ledFrameSize]
            var slots = [UInt8](repeating: 0, count: 96)
            for slot in 0..<32 {
                // Payload is reversed: slot 0 of the display is the last triplet.
                // Each triplet is BRG, and SliderView reads a slot as [g, r, b].
                let source = payload.startIndex + (31 - slot) * 3
                let target = slot * 3
                slots[target] = payload[source + 2]     // g
                slots[target + 1] = payload[source + 1] // r
                slots[target + 2] = payload[source]     // b
            }
            ledArray = slots
            ledBuffer.removeFirst(Self.ledFrameSize)
        }
    }
}
