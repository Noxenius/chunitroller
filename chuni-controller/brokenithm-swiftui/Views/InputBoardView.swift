//
//  InputBoardView.swift
//  brokenithm-swiftui
//
//  Created by Owen Cramer on 9/11/24.
//

import SwiftUI

struct InputBoardView: View {
    @Binding var connection: Listener?
    @Binding var airOn: Bool

    @State private var engine = TouchInputEngine()
    @Environment(InputSettings.self) private var settings
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { proxy in
            let rectWidth = proxy.size.width / 16
            let airHeight = proxy.size.height * settings.airHeightFraction
            let airBlockHeight = airHeight / 6
            let airTouching = engine.airTouching
            let lanesTouching = engine.lanesTouching
            VStack(spacing: 0) {
                if airOn {
                    AirInputView(
                        size: airHeight,
                        airTouching: .constant(airTouching),
                        connection: $connection,
                        showOutlines: settings.showAirOutlines,
                        simple: settings.simpleAir
                    )
                    if !settings.showAirOutlines && connection?.status == "Connected" {
                        // Without the tile borders the strip and the slider blur
                        // together, so draw one line between them. It is only
                        // needed once the PC is attached and the board is live.
                        Rectangle()
                            .fill(Color.white)
                            .frame(height: 1)
                    }
                }
                SliderView(lanesTouching: .constant(lanesTouching), connection: $connection, airOn: airOn)
            }
            .gesture(
                SpatialEventGesture()
                    .onChanged { events in
                        engine.handle(events: events)
                    }
                    .onEnded { _ in
                        engine.handleEnded()
                    }
            )
            .onAppear {
                // Capture the binding, not the current value: the listener is
                // created by ContentView after this view appears.
                let connection = $connection
                engine.onSend = { lanes, air in
                    connection.wrappedValue?.sendInput(arrayLane: lanes, arrayAir: air)
                }
                configure(rectWidth: rectWidth, airHeight: airHeight, airBlockHeight: airBlockHeight)
            }
            .onChange(of: rectWidth) {
                configure(rectWidth: rectWidth, airHeight: airHeight, airBlockHeight: airBlockHeight)
            }
            .onChange(of: airHeight) {
                configure(rectWidth: rectWidth, airHeight: airHeight, airBlockHeight: airBlockHeight)
            }
            .onChange(of: airOn) {
                configure(rectWidth: rectWidth, airHeight: airHeight, airBlockHeight: airBlockHeight)
            }
            .onChange(of: settings.releaseDelayMs) {
                configure(rectWidth: rectWidth, airHeight: airHeight, airBlockHeight: airBlockHeight)
            }
            .onChange(of: settings.laneSensitivity) {
                configure(rectWidth: rectWidth, airHeight: airHeight, airBlockHeight: airBlockHeight)
            }
            .onChange(of: settings.simpleAir) {
                configure(rectWidth: rectWidth, airHeight: airHeight, airBlockHeight: airBlockHeight)
            }
            .onChange(of: scenePhase) { _, phase in
                // Dropping to the background cancels touches without an .ended
                // event, so clear everything to avoid stuck zones.
                if phase != .active {
                    engine.reset()
                }
            }
        }
    }

    private func configure(rectWidth: CGFloat, airHeight: CGFloat, airBlockHeight: CGFloat) {
        engine.configure(
            layout: TouchBoardLayout(
                laneWidth: rectWidth,
                airHeight: airHeight,
                airBlockHeight: airBlockHeight,
                airEnabled: airOn,
                simpleAir: settings.simpleAir
            ),
            settings: settings
        )
    }
}

#Preview {
    InputBoardView(connection: .constant(nil), airOn: .constant(true))
        .environment(InputSettings())
}
