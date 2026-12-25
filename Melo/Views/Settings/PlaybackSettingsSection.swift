import SwiftUI

/// "Lecture" sections of the settings: volume, fades, speed, clips, equalizer and scrobbling.
struct PlaybackSettingsSection: View {
    @Environment(PlaybackSettings.self) private var playback

    var body: some View {
        @Bindable var playback = playback
        Section {
            Toggle("Normaliser le volume", isOn: $playback.normalizeVolume)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Fondu entre les titres")
                    Spacer()
                    Text(playback.fadeDuration == 0 ? String(localized: "Désactivé") : String(localized: "\(Int(playback.fadeDuration)) s"))
                        .font(.melo(.caption)).foregroundStyle(.secondary)
                }
                Slider(value: $playback.fadeDuration, in: PlaybackSettings.fadeRange, step: 1)
            }
            if playback.fadeDuration > 0 {
                Toggle("Superposer les deux titres", isOn: $playback.overlapsTracks)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Vitesse de lecture")
                    Spacer()
                    Text(verbatim: "×" + playback.speed.formatted(.number.precision(.fractionLength(0...2))))
                        .font(.melo(.caption)).foregroundStyle(.secondary)
                }
                Slider(value: $playback.speed, in: PlaybackSettings.speedRange, step: 0.05)
            }
            if playback.speed != 1 {
                Button("Revenir à la vitesse normale") { playback.speed = 1 }
            }
        } header: {
            Text("Lecture")
        } footer: {
            Text("La normalisation baisse les titres plus forts que la référence de YouTube (-14 LUFS). Le fondu baisse le son à la fin d'un titre et le remonte au début du suivant.")
        }
        Section {
            Toggle(clipText("Afficher les clips vidéo"), isOn: $playback.showsVideoClips)
        } footer: {
            Text(clipText("Le clip YouTube remplace la pochette dans le grand lecteur, quand il existe. Le son reste celui du titre : l'image peut être un peu décalée. Utilise plus de données et de batterie."))
        }
        Section {
            NavigationLink { EqualizerView() } label: {
                LabeledContent(L("Égaliseur et booster")) {
                    Text(isSoundChanged ? L("Activé") : L("Désactivé"))
                }
            }
            NavigationLink { ListenBrainzView() } label: {
                LabeledContent("ListenBrainz") {
                    Text(ListenBrainzStore.shared.userName ?? L("Non connecté"))
                }
            }
        }
    }

    private var isSoundChanged: Bool {
        let setup = EqualizerSettings.shared.setup
        return setup.isEnabled || setup.booster.isEnabled
    }
}
