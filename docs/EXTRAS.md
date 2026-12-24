# Radios, blind test, rétrospective, galerie, ListenBrainz, égaliseur, visualiseur

[← Documentation technique](DEVELOPPEMENT.md)

Les textes de ces écrans sont dans `Melo/Resources/Extras.xcstrings` et s'écrivent `L("…")` dans le code (`Support/ExtraStrings.swift`). Comme pour le catalogue principal, le français sert de clé : tout nouveau texte doit y être ajouté.

## Radios en direct

| Fichier | Rôle |
|---|---|
| `Services/Radio/RadioStation.swift` | station, lecture des réponses, stations déjà vues (`RadioRegistry`) |
| `Services/Radio/RadioDirectory.swift` | requêtes à Radio Browser et aiguillage (`RadioAwareMusicSource`) |
| `Services/Radio/RadioStore.swift` | stations favorites, pays, genres selon le thème |
| `Views/Radio/LiveRadioView.swift` | onglet « En direct » et badge du lecteur |

- Identifiants : `radio.` + identifiant de la station. Utiliser `track.isLive`.
- Seuls les flux `https` en MP3, AAC ou HLS sont gardés.
- Les serveurs de Radio Browser changent : `RadioDirectory.hosts` est essayé dans l'ordre.
- Une station muette pendant 15 s, ou coupée deux fois de suite, affiche « Cette station ne répond pas ».
- En direct : pas de déplacement, de vitesse, de fondu, d'historique ni de scrobbling. Reprendre après une pause rouvre le flux.
- Les favoris sont sous une clé `playback.`, donc dans la sauvegarde complète.

## Blind test

`Support/BlindTest.swift` choisit les questions, `ViewModels/BlindTestGame.swift` joue les extraits de 15 s. Le jeu a son propre `AVPlayer` : celui de l'app afficherait le titre sur l'écran verrouillé. Un extrait illisible est passé et ne compte pas.

## Rétrospective

`Views/Library/YearReviewView.swift` affiche `ListeningRecap` sur l'année en cours. Aucun calcul propre à cet écran.

## Galerie de thèmes

`ThemeGallery` lit `themes/index.json` puis les fichiers du dossier sur la branche `main`. Voir [themes/README.md](../themes/README.md). Les noms de fichiers sont vérifiés et les couleurs corrigées avec `madeReadable()`.

## ListenBrainz

- Un titre est envoyé après la moitié de sa durée ou 4 minutes d'écoute réelle (`ListeningProgress`), s'il dure au moins 30 s.
- Le jeton est dans le trousseau. Les écoutes non envoyées (1 000 au plus) partent à l'écoute suivante.
- Last.fm n'est pas pris en charge : il demande une clé et un secret d'application, qui seraient lisibles dans un dépôt public.

## Égaliseur et booster

`Services/Player/Equalizer.swift` : 5 filtres, un booster et un `MTAudioProcessingTap`. Avec l'égaliseur, le volume général baisse d'autant que la plus forte bande monte, pour éviter la saturation.

**Booster** : renfort sous 90 Hz (« Kick », 9 dB au plus), puis gain (« Puissance », 12 dB au plus), puis saturation douce qui garde le signal sous le maximum. Il suspend la normalisation du volume, qui annulerait son effet. Le bouton éclair du grand lecteur l'active ou le coupe ; ses niveaux se règlent dans le menu « … » du lecteur ou dans les réglages.

**Streaming** (`Services/Player/EffectAudio.swift`) : iOS n'appelle pas ce traitement pour le HLS. Quand un effet est actif, les segments audio de YouTube (étiquette ID3, puis AAC en ADTS) sont téléchargés, débarrassés de leur étiquette et mis bout à bout dans un fichier `.aac`, lu comme un fichier ordinaire.

- Le lecteur attend ce fichier 4 s au plus (`PlayerService.effectWait`). Ensuite, le flux normal démarre et le fichier le remplace en cours de lecture. Le titre suivant est préparé 20 s avant la fin.
- Un titre téléchargé démarre sur sa copie, puis passe au fichier, qui demande une connexion.
- Fichiers dans le dossier Caches, 300 Mo au plus. Titres de plus de 2 h, listes chiffrées ou autres formats : lecture normale, sans effet.
- Radios en direct : jamais d'effet.

## Visualiseur

| Fichier | Rôle |
|---|---|
| `Services/Player/SoundLevels.swift` | mesure de 16 bandes sur le fil audio (`BandMeter`), passage à l'interface (`SoundLevels`), mouvement (`LevelSmoother`) |
| `Views/Player/SoundVisualizer.swift` | barres, et pochette qui bat avec les kicks (`KickPulse`) |

- Désactivé par défaut (`EqualizerSetup.showsVisualizer`). Il ne change pas le son mais utilise le même traitement audio : il a donc besoin du fichier `.aac` et a les mêmes limites que l'égaliseur. Sans mesure, les barres restent plates.
- Le dessin suit la barre de lecture du thème (`ThemeScrubberKind`), y compris pour les thèmes personnalisés. Une nouvelle barre de lecture demande un `case` dans `VisualizerArt.draw`.
- Rien ne doit allouer de mémoire ni attendre un verrou dans `BandMeter` et `SoundLevels.publish` : le son craquerait.
- Masqué en direct et quand « Réduire les animations » est activé.

## Pas encore vérifié

Ces fonctions n'ont pas encore été essayées sur un iPhone : voir [TODO.md](../TODO.md).
