# Radios, blind test, rétrospective, galerie, ListenBrainz, égaliseur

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

## Égaliseur

`Services/Player/Equalizer.swift` : 5 filtres et un `MTAudioProcessingTap`, pour les fichiers importés seulement (`track.isLocal`). iOS n'appelle pas ce traitement pour le HLS, donc ni pour le streaming ni pour les téléchargements. Le volume général baisse d'autant que la plus forte bande monte, pour éviter la saturation.

## Pas encore vérifié

Ces fonctions n'ont pas encore été essayées sur un iPhone : voir [TODO.md](../TODO.md).
