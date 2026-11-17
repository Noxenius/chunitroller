//
//  AirInputView.swift
//  brokenithm-swiftui
//
//  Created by Owen Cramer on 9/11/24.
//

import SwiftUI

struct AirInputView: View {
    var size: CGFloat
    @Binding var airTouching: [UInt8]
    @Binding var connection: Listener?
    var showOutlines: Bool = true
    /// One full-height tile instead of the six protocol rows.
    var simple: Bool = false
    let airLanes = [4, 5, 2, 3, 0, 1]

    var body: some View {
        GeometryReader { _ in
            if simple {
                tile(touching: airTouching.contains(128))
            } else {
                VStack(spacing: 0) {
                    ForEach(0 ..< 6) { i in
                        tile(touching: airTouching[airLanes[i]] == 128)
                    }
                }
            }
        }
        .frame(maxHeight: size)
    }

    private func tile(touching: Bool) -> some View {
        Rectangle()
            .fill(touching && isConnected ? Color.gray.opacity(0.5) : .black)
            .border(Color.white, width: showOutlines && isConnected ? 1 : 0)
    }

    /// The ground slider stays dark without a live PC connection; the air tiles
    /// follow the same rule so a tap never lights up with nowhere to send it.
    /// The borders go too, so a disconnected board is a single black surface.
    private var isConnected: Bool {
        connection?.status == "Connected"
    }
}

#Preview {
    AirInputView(size: CGFloat(100), airTouching: .constant(.init(repeating: 0, count: 6)), connection: .constant(nil))
}
