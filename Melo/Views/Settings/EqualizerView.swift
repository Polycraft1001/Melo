import SwiftUI

/// 5 bands, the booster and the visualizer, for everything except live radio.
struct EqualizerView: View {
    var body: some View {
        @Bindable var settings = EqualizerSettings.shared
        Form {
            Group {
                Section {
                    Toggle(L("Booster de son"), isOn: $settings.setup.booster.isEnabled)
                    if settings.setup.booster.isEnabled {
                        level(L("Puissance"), value: $settings.setup.booster.power)
                        level(L("Kick"), value: $settings.setup.booster.kick)
                    }
                } footer: {
                    Text(L("Plus de volume et de basses, avec une saturation douce. Baisse le son de l'iPhone avant de l'activer : à fort volume, il peut abîmer tes oreilles et tes enceintes."))
                }
                Section {
                    Toggle(L("Visualiseur"), isOn: $settings.setup.showsVisualizer)
                } footer: {
                    Text(L("Dans le grand lecteur, des barres suivent la musique et la pochette bat avec les kicks. Masqué si « Réduire les animations » est activé sur l'iPhone."))
                }
                Section {
                    Toggle(L("Égaliseur"), isOn: $settings.setup.isEnabled)
                } footer: {
                    Text(L("L'égaliseur, le booster et le visualiseur marchent aussi en streaming. Melo charge alors le titre en entier : le son peut démarrer un peu plus tard et utiliser plus de données. Sans effet sur les radios en direct."))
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
        .navigationTitle(L("Égaliseur et booster"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func level(_ name: String, value: Binding<Double>) -> some View {
        let percent = "\(Int((value.wrappedValue * 100).rounded())) %"
        return HStack(spacing: 12) {
            Text(verbatim: name).font(.melo(.caption)).frame(width: 76, alignment: .leading)
            Slider(value: value, in: 0...1, step: 0.05)
                .accessibilityLabel(Text(verbatim: name))
                .accessibilityValue(Text(verbatim: percent))
            Text(verbatim: percent)
                .font(.melo(.caption)).monospacedDigit().foregroundStyle(Palette.textSecondary)
                .frame(width: 52, alignment: .trailing)
        }
    }

    private static func name(_ frequency: Double) -> String {
        frequency >= 1_000 ? "\((frequency / 1_000).formatted()) kHz" : "\(Int(frequency)) Hz"
    }
}

#Preview {
    NavigationStack { EqualizerView() }
}
