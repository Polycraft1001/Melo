<div align="center">

<img src="icon.png" width="128" alt="Icône de Melo : un melon coupé avec un symbole lecture">

# Melo

**Le lecteur de musique iPhone qui change complètement de tête selon ton humeur.**

Recherche et lecture directe depuis YouTube et YouTube Music, 8 thèmes complets, mode hors ligne, widgets et import de playlists.

[![Version](https://img.shields.io/github/v/release/Polycraft1001/Melo?label=version&color=3E8F63)](https://github.com/Polycraft1001/Melo/releases/latest)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-black?logo=apple)
![SwiftUI](https://img.shields.io/badge/SwiftUI-Swift%205-F05138?logo=swift&logoColor=white)
[![Licence MIT](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

[Installer](#installer) · [Thèmes](#thèmes) · [Fonctionnalités](#fonctionnalités) · [Développer](#développer) · [Documentation technique](docs/DEVELOPPEMENT.md)

</div>

> [!IMPORTANT]
> Projet personnel, non affilié à YouTube, YouTube Music ni Google. Les contenus appartiennent à leurs ayants droit respectifs. Melo n'utilise pas d'API officielle et n'est pas distribué sur l'App Store.

## Thèmes

Chaque thème change les couleurs, les formes, la police, le fond, le grand lecteur, la barre de lecture, les widgets et l'icône de l'app.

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

Le choix se fait dans **Réglages > Thème**.

## Fonctionnalités

**Écouter**
- Accueil personnalisé : titres « Pour toi », mixes et artistes à découvrir selon tes écoutes, tes likes et tes playlists
- Recherche de titres, d'albums et d'artistes, avec pages artiste complètes
- Radio à partir d'un titre, file de lecture, préchargement du titre suivant
- Mode hors ligne pour les playlists, avec volume normalisé comme en streaming
- Paroles synchronisées (LRCLIB), minuterie de veille, fondu et normalisation du volume

**Organiser**
- Import de playlists depuis YouTube, Spotify, Deezer, Apple Music, SoundCloud, un texte ou un CSV
- Synchronisation avec la playlist d'origine, tri, recherche et retrait des doublons
- Export en texte, en CSV ou en liens YouTube

**Au quotidien**
- Widgets d'accueil et d'écran verrouillé, Live Activity et Dynamic Island
- Récap d'écoute : top titres, top artistes, temps estimé
- Liquid Glass natif à partir d'iOS 26.1

## Installer

Il te faut un iPhone sous iOS 17 ou plus récent et [SideStore](https://sidestore.io) ou AltStore.

1. Dans SideStore, ouvre **Sources**, puis touche **+**.
2. Colle cette adresse :

   ```text
   https://raw.githubusercontent.com/Polycraft1001/Melo/main/source.json
   ```

3. Installe **Melo** depuis la source. L'app est signée avec ton propre Apple ID.

Tu peux aussi télécharger `Melo.ipa` depuis la [dernière version](https://github.com/Polycraft1001/Melo/releases/latest).

## Développer

Il te faut un Mac avec Xcode et [XcodeGen](https://github.com/yonaskolb/XcodeGen). Le projet Xcode est généré depuis `project.yml` et n'est pas suivi par Git.

```sh
git clone https://github.com/Polycraft1001/Melo.git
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
| `scripts/` | création de l'IPA et des icônes |

L'architecture, les tests, la publication d'une version et les pièges connus sont décrits dans la [documentation technique](docs/DEVELOPPEMENT.md).

## Contribuer

Les idées et les bugs sont les bienvenus dans les [issues](https://github.com/Polycraft1001/Melo/issues). Pour un bug, indique ton modèle d'iPhone, ta version d'iOS et celle de Melo.

Les commits sont petits, en français et préfixés : `feat:`, `fix:`, `perf:`, `docs:`.

## Licence

Le code de Melo est distribué sous [licence MIT](LICENSE).
