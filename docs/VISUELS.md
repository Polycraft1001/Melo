# Visuels des thèmes

[← Documentation technique](DEVELOPPEMENT.md)

La plupart des dessins suivent la zone pochette du thème (`ThemeStageKind`) ou sa barre de lecture (`ThemeScrubberKind`). Ils marchent donc aussi avec les thèmes personnalisés. Un nouveau `case` doit être ajouté dans chaque fichier ci-dessous.

| Fichier | Rôle |
|---|---|
| `Views/Player/SyncedLyricsList.swift` | paroles en grand, un style par thème (`LyricsLook`) |
| `Views/Components/CollectionCover.swift` | pochette des pages playlist et album, couleur de l'image en fond (`meloCollectionStyle`) |
| `Views/Player/MiniArtwork.swift` | pochette animée et progression du mini-lecteur |
| `Views/Player/TrackSwap.swift` | animation entre deux titres |
| `Views/Player/KickMotion.swift` | titre qui cogne (`KickPunch`), détection des drops (`DropDetector`) |
| `Views/Player/RaveView.swift` | mode rave |
| `Views/Home/ThemedRecentShelf.swift` | « Écoutés récemment » selon le thème |
| `Views/Components/MovingBackdrop.swift` | fonds animés |
| `Views/Components/ThemeReveal.swift` | transition entre deux thèmes |

- Les textes nouveaux sont dans `Resources/Visuals.xcstrings` et s'écrivent `V("…")`.
- **Karaoké** : LRCLIB ne donne que l'heure de chaque ligne. Les mots sont répartis à intervalles égaux, ce n'est pas un vrai calage mot à mot.
- **Titre qui cogne et mode rave** : ils utilisent les mesures du visualiseur et ont donc ses limites. Ouvrir le mode rave active le visualiseur, qui reste activé ensuite.
- **Mode rave** : l'app reste en portrait, c'est le dessin qui est tourné. Pas de flashs rapides : au moins 8 s entre deux explosions, qui s'effacent en 1,6 s. Ne pas réduire ces valeurs (risque d'épilepsie).
- **Fonds animés** : pluie, reflets et halos. Arrêtés en économie d'énergie, avec « Réduire les animations », ou dans Réglages > Interface.
- **Transition de thème** : une image de l'ancien thème est percée depuis le dernier toucher. Sans toucher récent (thème automatique), le changement est immédiat.

Ces visuels n'ont pas encore été essayés sur un iPhone : voir [TODO.md](../TODO.md).
