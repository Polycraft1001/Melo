<div align="center">

<img src="icon.png" width="128" alt="Icône de Melo : un melon coupé avec un symbole lecture">

# Melo

**Le lecteur de musique iPhone qui change complètement de tête selon ton humeur.**

Recherche et lecture directe depuis YouTube et YouTube Music, 18 thèmes complets, radios en direct, mode hors ligne, widgets et import de playlists.

[![Version](https://img.shields.io/github/v/release/toussaintrgn/Melo?label=version&color=3E8F63)](https://github.com/toussaintrgn/Melo/releases/latest)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-black?logo=apple)
![SwiftUI](https://img.shields.io/badge/SwiftUI-Swift%205-F05138?logo=swift&logoColor=white)
[![Licence MIT](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

[Installer](#installer) · [Thèmes](#thèmes) · [Fonctionnalités](#fonctionnalités) · [Développer](#développer) · [Documentation technique](docs/DEVELOPPEMENT.md)

</div>

> [!IMPORTANT]
> Projet personnel, non affilié à YouTube, YouTube Music ni Google. Les contenus appartiennent à leurs ayants droit respectifs. Melo n'utilise pas d'API officielle et n'est pas distribué sur l'App Store.

## Thèmes

Chaque thème change les couleurs, les formes, la police, le fond, le grand lecteur, la barre de lecture et les couleurs des widgets. Les 8 thèmes d'origine ont aussi leur propre icône d'app.

### Thèmes d'origine

| | Thème | Univers | Grand lecteur | Barre de lecture |
|:-:|---|---|---|---|
| <img src="Melo/Resources/Assets.xcassets/IconPreviewVinyl.imageset/IconPreviewVinyl.png" width="56" alt=""> | **Vinyle** | bois chaud et ambre | disque qui tourne et son bras | sillon et curseur |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewPoster.imageset/IconPreviewPoster.png" width="56" alt=""> | **Affiche** | encre et papier | pochette inclinée, ombre pleine | barre encrée |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewArcade.imageset/IconPreviewArcade.png" width="56" alt=""> | **Arcade** | néons et pixels | écran à lignes de balayage | segments LED |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewAurora.imageset/IconPreviewAurora.png" width="56" alt=""> | **Aurore** | verre et lumière | pochette et halo coloré | onde |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewHardtekk.imageset/IconPreviewHardtekk.png" width="56" alt=""> | **Hardtekk** | marbre noir et blanc, lettres géantes, touches de rouge | pochette en noir et blanc devant le titre géant | onde en points d'imprimerie |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewWhitegirl.imageset/IconPreviewWhitegirl.png" width="56" alt=""> | **White Girl Music** | pop star des années 2000, rose vif et strass | CD irisé qui tourne, cadre en strass et nœud | tube de gloss |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewDisco.imageset/IconPreviewDisco.png" width="56" alt=""> | **Disco** | nuit prune et or | boule à facettes qui tourne | lumières de piste |
| <img src="Melo/Resources/Assets.xcassets/IconPreviewLofi.imageset/IconPreviewLofi.png" width="56" alt=""> | **Lo-fi** | soir de pluie, vert sauge | cassette et ses bobines | bande magnétique |

### Thèmes signature

Dix scènes illustrées, avec un titre géant qui suit les kicks quand le visualiseur est activé.

| Thème | Univers | Grand lecteur |
|---|---|---|
| **Acid** | jaune fluo et rose | smiley qui tourne et ondes liquides |
| **Drift** | phonk et nuit violette | traînées de feux arrière |
| **Entrepôt** | béton et jaune de chantier | lasers verts et bandes de sécurité |
| **Vaporwave** | rose et cyan rétro | soleil découpé et grille qui défile |
| **Métal** | noir, chrome et feu | titre chromé, pointes et braises |
| **Glitch** | signal cassé jaune et cyan | titre et pochette dédoublés |
| **Manga** | encre noire, blanc et rouge | lignes de vitesse et bulle |
| **Jazz 60** | bleu nuit, crème et orange | pochette bleue et grandes barres de couleur |
| **Cathédrale** | vitraux et or | rosace qui tourne, pochette en arc gothique |
| **Estampe** | papier, bleu et rouge | soleil rouge et vagues japonaises |

Un appui long sur la carte d'un thème signature en fait une copie modifiable.

Le choix se fait au premier lancement, puis dans **Réglages > Thème**. Tu peux aussi créer tes propres thèmes et les partager par fichier, lien ou QR code (voir [le guide des thèmes](docs/THEMES.md)), ou en installer depuis la [galerie](themes/README.md).

## Fonctionnalités

### Accueil et découverte

- Premier lancement en 3 étapes : choisir un thème, importer une playlist, lancer un titre
- Carte « Reprendre » avec le dernier titre écouté, et raccourcis vers tes titres likés, playlists et titres récents
- « Pour toi », « Tes mixes » et « Artistes à découvrir », selon tes écoutes, tes likes et tes playlists
- « Parce que tu écoutes… », tes artistes, tes incontournables et tes écoutes récentes
- Mix aléatoire d'un artiste par un appui long
- Actualisation en tirant la page vers le bas

### Recherche

- Suggestions pendant la saisie et recherches récentes
- Filtres : tout, titres, vidéos, artistes, albums, playlists
- 12 genres et ambiances à parcourir
- Pages artiste : titres populaires, albums, singles, vidéos, artistes similaires et présentation
- Pages album et playlist, à lire, à ajouter à la file ou à enregistrer dans une de tes playlists

### Radios en direct

- Des stations du monde entier avec [Radio Browser](https://www.radio-browser.info), par pays, par genre ou par nom
- Stations favorites, et genres proposés selon le thème
- Lecteur adapté au direct, avec minuterie de veille

### Lecture

- Lecture en arrière-plan, avec commandes sur l'écran verrouillé, dans le centre de contrôle et au casque
- Lecture aléatoire, répétition de la file ou du titre, AirPlay
- File d'attente : « Lire ensuite », ajout à la fin, réorganisation par glisser-déposer, retrait et saut direct à un titre
- Radio à partir d'un titre
- Paroles synchronisées (LRCLIB) en plein écran : touche une ligne pour aller à ce passage ; texte simple si la version synchronisée n'existe pas
- Minuterie de veille : durées proposées, durée libre ou fin du titre
- Vitesse de lecture de ×0,5 à ×2
- Fondu entre les titres, réglable de 0 à 12 s, avec ou sans superposition
- Normalisation du volume, y compris hors ligne
- Préchargement du titre suivant, et passage automatique au suivant quand un titre est indisponible
- Gestes : balayer la pochette pour changer de titre, vers le bas pour fermer le lecteur
- Partage du lien YouTube Music d'un titre

### Son et visualiseur

- Égaliseur 5 bandes, en streaming et pour tes fichiers importés
- Booster : renfort du kick et de la puissance, avec un bouton dans le grand lecteur
- Visualiseur dessiné selon le thème, et mode rave à l'horizontale
- Sans effet sur les radios en direct et les titres de plus de 2 h. Un titre téléchargé a besoin d'une connexion pour recevoir ces effets, sauf si son fichier audio est déjà en cache

### Bibliothèque et playlists

- Titres likés, avec filtre
- Historique classé par jour, à effacer titre par titre ou en entier
- Playlists : création, renommage, suppression, réorganisation et ajout depuis n'importe quelle liste
- Recherche dans une playlist, tri par titre, artiste, durée ou ajout récent
- Retrait des doublons
- Export en texte, en CSV ou en liens YouTube
- Lecture de tes propres fichiers audio (MP3, M4A, FLAC)
- Blind test à partir de tes playlists : un extrait, 4 réponses

### Mon serveur

- Connexion à ton serveur **Navidrome** (ou compatible Subsonic) ou **Jellyfin**, dans **Bibliothèque > Mon serveur**
- Playlists, albums récents et recherche dans ta collection
- Titres à liker et à mélanger avec ceux de YouTube Music dans tes playlists
- Jeton de connexion gardé dans le trousseau de l'iPhone, jamais ton mot de passe
- Hors de ton réseau local, le serveur doit être en `https`. Ses titres ne se téléchargent pas hors ligne

### Hors ligne

- Téléchargement d'une playlist entière ou des titres manquants, y compris en arrière-plan
- Copie locale lue en priorité, avec une icône sur les titres téléchargés
- Suppression des téléchargements d'une playlist en un geste

### Import de playlists

| Source | Ce qui est accepté |
|---|---|
| YouTube, YouTube Music | playlists publiques ou non répertoriées |
| Spotify | playlists et albums publics |
| Deezer | playlists publiques, liens courts compris |
| Apple Music | playlists et albums partagés publiquement |
| SoundCloud | playlists publiques |
| Texte ou CSV | un titre par ligne (`Artiste - Titre`), ou un export CSV comme celui d'Exportify |

- Aperçu avant l'enregistrement : décoche des titres ou remplace une correspondance à la main
- Création d'une playlist ou ajout à une playlist existante, sans doublon
- Synchronisation avec la playlist d'origine, qui n'ajoute que les nouveaux titres
- Correspondances mémorisées pour réimporter plus vite
- Notification à la fin si l'app est en arrière-plan

### Récap d'écoute

- Sur 7 jours, 30 jours, l'année ou depuis le début
- Top 5 des titres et des artistes, temps d'écoute estimé, nombre d'écoutes, de titres et d'artistes
- Répartition par heure, heure préférée et plus longue série de jours
- Rétrospective de l'année en pages animées, à partager en image
- Calculé sur l'iPhone à partir de l'historique
- Envoi des écoutes à ListenBrainz, si tu connectes ton compte

### Widgets et système

- Widget « En lecture » en petit, moyen et grand format, et sur l'écran verrouillé
- Widget « Écoutés récemment » : un toucher relance le titre
- Live Activity et Dynamic Island avec pochette, progression et commandes
- Liquid Glass natif à partir d'iOS 26.1
- Interface en français et en anglais, selon la langue de l'iPhone

### Personnalisation

En plus des 18 thèmes et des tiens, dans **Réglages** :

- 9 icônes d'app, qui peuvent suivre le thème
- Mode clair, sombre ou automatique
- Couleur d'accent : celle du thème, celle de la pochette en cours ou 10 couleurs fixes

Dans **Réglages > Avancé** :

- Fond du lecteur : thème, pochette floutée, dégradé ou uni
- Mini-lecteur flottant ou ancré (avant iOS 26.1), forme des pochettes et densité des listes
- Fonds animés (pluie, reflets, halos, lasers, braises…) et retours haptiques désactivables

## Installer

Il te faut un iPhone sous iOS 17 ou plus récent et [SideStore](https://sidestore.io) ou AltStore.

1. Dans SideStore, ouvre **Sources**, puis touche **+**.
2. Colle cette adresse :

   ```text
   https://raw.githubusercontent.com/toussaintrgn/Melo/main/source.json
   ```

3. Installe **Melo** depuis la source. L'app est signée avec ton propre Apple ID.

Tu peux aussi télécharger `Melo.ipa` depuis la [dernière version](https://github.com/toussaintrgn/Melo/releases/latest).

## Développer

Il te faut un Mac avec Xcode et [XcodeGen](https://github.com/yonaskolb/XcodeGen). Le projet Xcode est généré depuis `project.yml` et n'est pas suivi par Git.

```sh
git clone https://github.com/toussaintrgn/Melo.git
cd Melo
brew install xcodegen
xcodegen generate
open Melo.xcodeproj
```

Pour lancer l'app sur ton iPhone, remplace `DEVELOPMENT_TEAM` dans `project.yml` par ton équipe.

| Dossier | Contenu |
|---|---|
| `Melo/` | l'app : modèles, services, vues |
| `MeloWidgets/` | widgets et Live Activity |
| `Shared/` | code commun à l'app et aux widgets |
| `MeloTests/` | tests (Swift Testing) |
| `themes/` | galerie de thèmes lue par l'app |
| `scripts/` | création de l'IPA et des icônes |

L'architecture, les tests, la publication d'une version et les pièges connus sont décrits dans la [documentation technique](docs/DEVELOPPEMENT.md). Les radios, le blind test, la galerie, ListenBrainz, l'égaliseur et le visualiseur ont [leur propre page](docs/EXTRAS.md), les dessins des thèmes [aussi](docs/VISUELS.md).

## Contribuer

Les idées et les bugs sont les bienvenus dans les [issues](https://github.com/toussaintrgn/Melo/issues). Pour un bug, indique ton modèle d'iPhone, ta version d'iOS et celle de Melo. Pour proposer un thème, suis [ce guide](themes/README.md).

Les commits sont petits, en français et préfixés : `feat:`, `fix:`, `perf:`, `docs:`.

## Licence

Le code de Melo est distribué sous [licence MIT](LICENSE).
