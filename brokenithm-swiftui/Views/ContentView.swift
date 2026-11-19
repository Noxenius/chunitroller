//
//  ContentView.swift
//  brokenithm-swiftui
//
//  Created by Owen Cramer on 8/27/24.
//

import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) var scenePhase
    @State var connection: Listener? = nil
    @State var touchSettingsShowing: Bool = false
    @State var inputSettings = InputSettings()
    @AppStorage("airOn") var airOn: Bool = false
    
    var body: some View {
        ZStack {
            Rectangle()
                .foregroundStyle(.black)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Menu {
                        Button("Touch Settings", systemImage: "hand.tap") {
                            touchSettingsShowing.toggle()
                        }
                        Button("Restart Connection", systemImage: "arrow.clockwise") {
                            try? connection?.restart()
                        }
                        Button("Tap Card", systemImage: "person.text.rectangle") {
                            connection?.tapCard()
                        }
                        Button("Insert Coin", systemImage: "dollarsign.circle") {
                            connection?.insertCoin()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                            .padding(.horizontal)
                            .padding(.vertical, 5)
                            .foregroundStyle(.white)
                    }
                }
                InputBoardView(connection: $connection, airOn: $airOn)
            }
            if connection?.status != "Connected" {
                // Centred over the whole board, and never steals a touch from
                // the slider underneath it.
                Text(connection?.status ?? "Not Connected")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea(edges: [.bottom])
        .environment(inputSettings)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                try? connection?.restart()
            }
        }
        .onChange(of: airOn) {
            connection?.enableAir(enabled: airOn)
        }
        .onChange(of: inputSettings.releaseDelayMs) {
            inputSettings.save()
        }
        .onChange(of: inputSettings.laneSensitivity) {
            inputSettings.save()
        }
        .onChange(of: inputSettings.airHeightFraction) {
            inputSettings.save()
        }
        .onChange(of: inputSettings.showAirOutlines) {
            inputSettings.save()
        }
        .onChange(of: inputSettings.simpleAir) {
            inputSettings.save()
        }
        .onChange(of: inputSettings.showPerTileSensitivity) {
            inputSettings.save()
        }
        .onChange(of: inputSettings.showTouchIndicators) {
            inputSettings.save()
        }
        .onChange(of: inputSettings.solidTouchIndicators) {
            inputSettings.save()
        }
        .onAppear {
            // Recreating the listener here would bind 24864 a second time. The
            // throwing init then fails, `try?` yields nil, and assigning it
            // drops the only listener that was working.
            if connection == nil {
                connection = try? Listener()
                connection?.start()
            }
        }
        .sheet(isPresented: $touchSettingsShowing, content: {
            TouchSettingsView(airOn: $airOn)
                .environment(inputSettings)
                .presentationDragIndicator(.visible)
        })
        
    }
}

#Preview {
    ContentView()
}
