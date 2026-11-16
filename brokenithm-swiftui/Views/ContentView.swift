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
                    if connection != nil {
                        Text(connection!.status)
                            .padding(.horizontal)
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    
                    Menu {
                        Toggle(isOn: $airOn.animation(.bouncy(duration: 0.3, extraBounce: 0.2))) {
                            Text("Air Input")
                        }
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
                        Image(systemName: "chevron.down.circle")
                            .font(.title2)
                            .padding(.horizontal)
                            .padding(.vertical, 5)
                            .foregroundStyle(.white)
                    }
                }
                .background(Gradient(colors: [connection?.status == "Connected" ? .green.mix(with: .white, by: 0.2).opacity(0.7) : .red.opacity(0.7), .black.opacity(0.05)]))
                Rectangle()
                    .foregroundStyle(.ultraThinMaterial)
                    .frame(height: 3)
                    .ignoresSafeArea()
                InputBoardView(connection: $connection, airOn: $airOn)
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
        .onChange(of: inputSettings.showPerTileSensitivity) {
            inputSettings.save()
        }
        .onAppear {
            connection = try? Listener()
            if connection != nil {
                connection?.start()
            }
        }
        .sheet(isPresented: $touchSettingsShowing, content: {
            TouchSettingsView()
                .environment(inputSettings)
                .presentationDragIndicator(.visible)
        })
        
    }
}

#Preview {
    ContentView()
}
