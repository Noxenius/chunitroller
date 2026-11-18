//
//  SliderView.swift
//  brokenithm-swiftui
//
//  Created by Owen Cramer on 9/11/24.
//

import SwiftUI

struct SliderView: View {
    @Binding var lanesTouching: [UInt8]
    @Binding var connection: Listener?

    var airOn: Bool

    @Environment(InputSettings.self) private var settings

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ForEach(0 ..< 16) { i in

                    Rectangle()
                        .fill(getColor(con: connection, i: i, laneSplit: false))
                        .foregroundStyle(.ultraThinMaterial)
                        .overlay {
                            if i < 15 {
                                Rectangle()
                                    .fill(getColor(con: connection, i: i, laneSplit: true))
                                    .frame(width: 5)
                                    .padding(.leading, proxy.size.width / 16)
                            }
                        }
                        .overlay {
                            // Original app look: the whole tile turns white while
                            // it is held, instead of only the touched LED slot.
                            if settings.showTouchIndicators && settings.solidTouchIndicators,
                               isTouching(i) {
                                Rectangle()
                                    .fill(Color.white)
                                    .allowsHitTesting(false)
                            }
                        }
                }
            }
        }
    }

    /// True when either slot of this lane is pressed.
    private func isTouching(_ lane: Int) -> Bool {
        guard lanesTouching.indices.contains(lane * 2) else { return false }
        return lanesTouching[lane * 2] >= 128
            || lanesTouching[lane * 2 + 1] >= 128
    }

    private func getColor(con: Listener?, i: Int, laneSplit: Bool) -> Color {
        if con == nil {
            return .black
        }

        // Hiding the touch indicators must not hide the game colours, so only
        // the synthetic white fallback is suppressed here. It is identified by
        // being pure white while the lane is pressed.
        if !settings.showTouchIndicators && isTouching(i) && isWhite(i, laneSplit: laneSplit) {
            return .black
        }

        if laneSplit {
            return Color(red: Double((con?.ledArray[(i * 2) * 3 + 4])!) / 255, green: Double((con?.ledArray[(i * 2) * 3 + 3])!) / 255, blue: Double((con?.ledArray[(i * 2) * 3 + 5])!) / 255)
        }

        return Color(red: Double((con?.ledArray[(i * 2) * 3 + 1])!) / 255, green: Double((con?.ledArray[(i * 2) * 3])!) / 255, blue: Double((con?.ledArray[(i * 2) * 3 + 2])!) / 255)
    }

    private func isWhite(_ i: Int, laneSplit: Bool) -> Bool {
        let base = laneSplit ? (i * 2) * 3 + 3 : (i * 2) * 3
        guard let array = connection?.ledArray, array.indices.contains(base + 2) else { return false }
        return array[base] == 255 && array[base + 1] == 255 && array[base + 2] == 255
    }

}

#Preview {
    SliderView(lanesTouching: .constant(Array(repeating: 0, count: 32)), connection: .constant(nil), airOn: true)
        .environment(InputSettings())
}
