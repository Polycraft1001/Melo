import SwiftUI

/// 5 bands, for the files imported by the user.
struct EqualizerView: View {
    var body: some View {
        @Bindable var settings = EqualizerSettings.shared
        Form {
            Group {
                Section {
                    Toggle(L("Égaliseur"), isOn: $settings.setup.isEnabled)
                } footer: {
                    Text(L("Seulement pour tes fichiers importés : iOS ne permet pas de modifier le son des titres en streaming ou téléchargés."))
                }
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(EqualizerPreset.allCases) { preset in
                                Chip(text: Text(preset.title), isSelected: settings.preset == preset) {
                                    settings.setup.gains = preset.gains
                                }
                            }
                        }
                    }
                    ForEach(EqualizerSetup.frequencies.indices, id: \.self) { band in
                        let name = Self.name(EqualizerSetup.frequencies[band])
                        let gain = settings.setup.gains[band]
                        HStack(spacing: 12) {
                            Text(verbatim: name).font(.melo(.caption)).frame(width: 60, alignment: .leading)
                            Slider(value: $settings.setup.gains[band], in: EqualizerSetup.gainRange, step: 1)
                                .accessibilityLabel(Text(verbatim: name))
                                .accessibilityValue(Text(verbatim: "\(Int(gain)) dB"))
                            Text(verbatim: "\(gain > 0 ? "+" : "")\(Int(gain)) dB")
                                .font(.melo(.caption)).monospacedDigit().foregroundStyle(Palette.textSecondary)
                                .frame(width: 52, alignment: .trailing)
                        }
                    }
                }
                .disabled(!settings.setup.isEnabled)
            }
            .listRowBackground(Palette.surface)
        }
        .scrollContentBackground(.hidden)
        .background { ThemeBackground() }
        .navigationTitle(L("Égaliseur"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private static func name(_ frequency: Double) -> String {
        frequency >= 1_000 ? "\((frequency / 1_000).formatted()) kHz" : "\(Int(frequency)) Hz"
    }
}

#Preview {
    NavigationStack { EqualizerView() }
}
