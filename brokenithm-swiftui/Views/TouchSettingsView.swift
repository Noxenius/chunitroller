//
//  TouchSettingsView.swift
//  brokenithm-swiftui
//
//  Per-tile activation sensitivity plus a global release delay. The delay is
//  the important one for multi-touch play: it keeps a zone pressed for a few
//  extra milliseconds so two fingers resting near a border cannot produce a
//  stream of press/release packets.
//

import Foundation
import SwiftUI

/// Settings sheet for touch behaviour, presented from the top-right menu.
struct TouchSettingsView: View {
    @Environment(InputSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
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
                            step: 1,
                            minimumValueLabel: {
                                Text("0")
                                    .font(.caption)
                            },
                            maximumValueLabel: {
                                Text("250")
                                    .font(.caption)
                            },
                            label: {
                                Text("Release Delay")
                            }
                        )
                    }
                } header: {
                    Text("Release Delay")
                } footer: {
                    Text("How long a tile or air zone stays pressed after your finger leaves it. Raise this if tiles flicker or the PC floods with input while several fingers are down.")
                }

                Section {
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
                                    set: { newValue in
                                        var values = settings.laneSensitivity
                                        values[lane] = newValue
                                        settings.laneSensitivity = values
                                    }
                                ),
                                in: 0...1
                            )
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
    TouchSettingsView()
        .environment(InputSettings())
}
