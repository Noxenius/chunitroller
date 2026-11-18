//
//  TouchSettingsView.swift
//  brokenithm-swiftui
//
//  Air strip height, air outlines, the global release delay and tile
//  sensitivity. The delay is the important one for multi-touch play: it keeps a
//  zone pressed for a few extra milliseconds so two fingers resting near a
//  border cannot produce a stream of press/release packets.
//

import Foundation
import SwiftUI

/// Settings sheet for touch behaviour, presented from the top-right menu.
struct TouchSettingsView: View {
    @Binding var airOn: Bool
    @Environment(InputSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $airOn.animation(.bouncy(duration: 0.3, extraBounce: 0.2))) {
                        Text("Air Input")
                    }
                    if airOn {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Air Height")
                                Spacer()
                                Text(String(format: "%.0f%%", settings.airHeightFraction * 100))
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            Slider(
                                value: $settings.airHeightFraction,
                                in: InputSettings.minAirHeightFraction...InputSettings.maxAirHeightFraction
                            )
                        }
                        Toggle("Air Tile Outlines", isOn: $settings.showAirOutlines)
                        Toggle("Simple Air Input", isOn: $settings.simpleAir)
                    }
                } header: {
                    Text("Air Input")
                } footer: {
                    if airOn {
                        Text("How much of the screen the air strip takes, whether its tiles draw a white border, and whether it is split into six rows or one full-height tile.")
                    } else {
                        Text("The air strip is hidden. Turn this on to show it and to set its height, outlines and row layout.")
                    }
                }

                Section {
                    Toggle("Show Touch Indicators", isOn: $settings.showTouchIndicators)
                    if settings.showTouchIndicators {
                        Toggle("Solid Tile Highlight", isOn: $settings.solidTouchIndicators)
                    }
                } header: {
                    Text("Touch Indicators")
                } footer: {
                    if settings.showTouchIndicators {
                        Text("Whether a held tile lights up white. Solid Tile Highlight restores the original look, where the whole tile turns into one white rectangle instead of only the touched LED slot.")
                    } else {
                        Text("Held tiles are not highlighted. The slider shows only the colours the game sends, which is what you want once the cabinet LEDs are working.")
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Release Delay")
                            Spacer()
                            Text(String(format: "%.0f ms", settings.releaseDelayMs))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(
                            value: $settings.releaseDelayMs,
                            in: 0...InputSettings.maxReleaseDelayMs,
                            step: 1
                        )
                    }
                    .listRowSeparator(.hidden)
                } header: {
                    Text("Release Delay")
                } footer: {
                    Text("How long a tile or air zone stays pressed after your finger leaves it. Raise this if tiles flicker or the PC floods with input while several fingers are down.")
                }

                Section {
                    if !settings.showPerTileSensitivity {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("All Tiles")
                                Spacer()
                                Text(String(format: "%.0f%%", settings.globalSensitivity * 100))
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            Slider(
                                value: Binding(
                                    get: { settings.globalSensitivity },
                                    set: { settings.globalSensitivity = $0 }
                                ),
                                in: 0...1
                            )
                        }
                    }
                    Toggle("Set Tiles Individually", isOn: $settings.showPerTileSensitivity)
                    if settings.showPerTileSensitivity {
                        ForEach(0..<InputSettings.laneCount, id: \.self) { lane in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Tile \(lane + 1)")
                                    Spacer()
                                    Text(String(format: "%.0f%%", settings.laneSensitivity[lane] * 100))
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                                Slider(
                                    value: Binding(
                                        get: { settings.laneSensitivity[lane] },
                                        set: { settings.setSensitivity($0, for: lane) }
                                    ),
                                    in: 0...1
                                )
                            }
                        }
                    }
                } header: {
                    Text("Tile Sensitivity")
                } footer: {
                    Text("100% keeps the original behaviour, where the edge of a tile also presses its neighbour. Lower values shrink that edge band so only a deliberate touch activates the tile.")
                }

                Section {
                    Button("Reset to Defaults", role: .destructive) {
                        settings.reset()
                    }
                }
            }
            .navigationTitle("Touch Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onDisappear {
                settings.save()
            }
        }
    }
}

#Preview {
    TouchSettingsView(airOn: .constant(true))
        .environment(InputSettings())
}
