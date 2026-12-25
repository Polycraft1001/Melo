# Melo : documentation technique

[← Retour au README](../README.md) · [Ce qui reste à faire](../TODO.md) · [Thèmes personnalisés](THEMES.md)

⚠️ **Projet personnel.** La règle App Store 5.2.3, les règles AdMob et les CGU de YouTube rendent une publication publique risquée. Toute publicité future doit passer par un protocole `AdProvider` (pas encore écrit).

## Stack

- Swift 5.9+ (projet en mode Swift 5, **vérification complète de la concurrence**), iOS 17 minimum, iPhone uniquement.
- SwiftUI, MVVM avec `@Observable`, AVPlayer, MediaPlayer (Now Playing, commandes à distance), SwiftData.
- Flux audio : **HLS via le client InnerTube `VISIONOS`** (voir « Performance »), avec en secours la dépendance SPM [`alexeichhorn/YouTubeKit`](https://github.com/alexeichhorn/YouTubeKit) (`minorVersion 0.4.12`).
- Code en anglais, interface en français (langue source) et en anglais (voir « Traductions »).

## Générer et compiler

Le projet Xcode est **généré** par [XcodeGen](https://github.com/yonaskolb/XcodeGen) depuis `project.yml` (écrit en syntaxe JSON). `Melo.xcodeproj` est ignoré par Git.

```sh
xcodegen generate
```

- Bundle ID `org.francestudent.melo`, Team ID dans `project.yml`.
- `INFOPLIST_FILE` = `Melo/Resources/Info.plist` (contient `UIBackgroundModes: audio`).
- Après avoir ajouté/supprimé un fichier Swift, relancer `xcodegen generate`.

Vérification rapide de compilation (sans signature) :

```sh
xcodebuild build-for-testing -project Melo.xcodeproj -scheme Melo \
  -destination "generic/platform=iOS Simulator" \
  -clonedSourcePackagesDirPath .build/spm CODE_SIGNING_ALLOWED=NO
```

## Installer avec SideStore

Source SideStore / AltStore : `https://raw.githubusercontent.com/toussaintrgn/Melo/main/source.json`
(SideStore → Sources → « + » → coller l'URL ; SideStore re-signe l'IPA avec ton Apple ID).

Publier une version :
1. Augmenter `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` dans `project.yml`.
2. Écrire les notes dans `docs/releases/X.Y.Z.md`. La première ligne est la description courte affichée par SideStore.
3. Lancer à la main le workflow **Release** (`.github/workflows/release.yml`, onglet Actions de GitHub).

Le workflow exécute `scripts/release.sh` : il crée l'IPA, publie la release `vX.Y.Z`, puis ajoute la version à `source.json` sur `main`. Il s'arrête si les notes manquent ou si la release existe déjà.

Pour obtenir seulement l'IPA : `./scripts/build-ipa.sh` → `dist/Melo.ipa` avec signature ad hoc (affiche version, build et taille).

Icône : générée par `python3 scripts/make-icon.py` (Pillow) → `AppIcon.appiconset/AppIcon.png` (1024 px, sans transparence) et `icon.png` (512 px, utilisée par la source SideStore). Melon coupé, anneau de pépins et symbole lecture.

Le même script dessine une icône par thème d'origine (`AppIconVinyl`, `AppIconHardtekk`…, à déclarer aussi dans `project.yml`) et les aperçus `IconPreview…` des réglages. `AppIconSection` les propose et, par défaut, l'icône suit le thème quand on en change.

## Traductions

| Fichier | Contenu | Écriture dans le code |
|---|---|---|
| `Melo/Resources/Localizable.xcstrings` | textes de l'app | `Text("…")`, `String(localized: "…")` |
| `Melo/Resources/Extras.xcstrings` | radios, blind test, égaliseur… ([EXTRAS.md](EXTRAS.md)) | `L("…")` |
| `Melo/Resources/Visuals.xcstrings` | visuels des thèmes ([VISUELS.md](VISUELS.md)) | `V("…")` |
| `Melo/Resources/Clips.xcstrings` | clips vidéo | `clipText("…")` |
| `Melo/Resources/Guide.xcstrings` | premier lancement et réglages avancés | `guideText("…")` |
| `Melo/Resources/InfoPlist.xcstrings` | messages des demandes d'autorisation | |
| `MeloWidgets/Localizable.xcstrings` | textes des widgets | |

- Le texte français sert de clé. **Ajouter ou modifier un texte dans le code = l'ajouter au catalogue**, sinon il reste en français pour tout le monde.
- `Text("…")`, `Button("…")`, etc. sont traduits tout seuls. Une `String` ne l'est qu'avec `String(localized: "…")`. Une interpolation donne une clé avec `%lld` (entier) ou `%@` (texte).
- Un même mot peut avoir deux sens : « Titres » est traduit par « Songs ». Pour un autre sens, utiliser une clé différente (« Titres de l'interface »).
- La langue suit celle de l'iPhone, ou Réglages iOS → Melo → Langue.
- Pas encore traduit : les phrases Siri.

## Tests

GitHub Actions compile l'app et lance les tests à chaque push, sur toutes les branches (`.github/workflows/swift.yml`). Les résultats sont dans l'onglet Actions.

En local, avec Swift Testing : sur un simulateur (`-destination 'platform=iOS Simulator,name=iPhone 18 Pro'`) ou sur un Mac Apple Silicon en mode « Designed for iPhone » :

```sh
xcodebuild test -project Melo.xcodeproj -scheme Melo \
  -destination 'id=<ID-du-Mac>' \
  -clonedSourcePackagesDirPath .build/spm -allowProvisioningUpdates
```

- `<ID-du-Mac>` : voir `xcodebuild -showdestinations -scheme Melo` (destination « My Mac (Designed for iPhone) »).
- Le schéma lance les tests en français (`language` et `region` dans `project.yml`), car certains comparent des textes de l'interface.
- Tests réseau réels (désactivés par défaut) : préfixer par `TEST_RUNNER_MELO_LIVE_TESTS=1`.
- Cibler une fonction : `"-only-testing:MeloTests/Suite/fonction()"` (parenthèses obligatoires).

Principales suites :

| Suite | Contenu |
|---|---|
| `ModelTests` | modèles, formatage des durées, `StreamInfo` (expiration) |
| `InnerTubeParserTests` | parsing sur fixtures réelles (`MeloTests/Fixtures`, recherche « daft punk » fr/FR) |
| `InnerTubeStreamResolverTests` | parsing de la réponse `player` VISIONOS, choix de la piste audio HLS, `visitorData` |
| `StreamURLCacheTests` | cache d'URL (actor) : expiration, requêtes concurrentes partagées, éviction |
| `PlaybackQueueTests` | file de lecture pure (shuffle, repeat, lire ensuite, déplacement) |
| `OverlapAndSpeedTests` | superposition des titres et vitesse de lecture |
| `LibraryRepositoryTests` | SwiftData en mémoire (favoris, playlists, historique, réglages) |
| `PlaylistToolsTests` | tri, filtre, export, doublons |
| `PlaylistImportTests` | détection des liens, parsing Spotify (fixture réelle réduite), Deezer, liste texte, score de correspondance |
| `CustomThemeTests` | thèmes personnalisés |
| `MusicServerTests` | adresses, jeton Subsonic, lecture des réponses Navidrome et Jellyfin, aucun identifiant stocké |
| `LocalizationTests` | la traduction anglaise est bien incluse dans l'app |
| `UISmokeTests` | chaque écran et chaque étape du premier lancement se rend sans crash ; lancer une lecture depuis la racine ne crashe pas |
| `LiveMusicSourceTests` | *(réseau)* recherche réelle + `playerReallyStartsPlaying` |
| `StartupTimingTests` | *(réseau)* résolution rapide, démarrage AVPlayer + seek, comparaison YouTubeKit |
| `LiveImportTests` | *(réseau)* album Spotify réel lu et retrouvé sur YouTube Music, playlist Deezer réelle |

## Architecture

```
Melo/
├─ App/         MeloApp, AppEnvironment (conteneur de dépendances .live()/.preview()), RootView (TabView 5 onglets,
│               mini-lecteur en safeAreaInset, lecteur en fullScreenCover, extension .meloEnvironment(env))
├─ Models/      Track, Artist, Album, Playlist, SearchCategory, SearchResult/SearchItem, StreamInfo, RepeatMode,
│               AppearanceOptions (thème, accent, fonds, coins, densité…), AppSkin, CustomTheme,
│               BrowseCategory (tuiles de genres, onglet Rechercher)
├─ Services/
│  ├─ MusicSource/ MusicSourceService (protocole), YouTubeMusicSource, InnerTubeClient, InnerTubeParser, JSONNode,
│  │               InnerTubeStreamResolver (HLS VISIONOS, rapide) + VisitorDataProvider,
│  │               StreamResolver (YouTubeKit, secours), StreamURLCache (actor), MusicSourceError, MockMusicSource
│  ├─ MusicServer/ MusicServer (protocole, aiguillage, adresses), SubsonicClient (Navidrome), JellyfinClient,
│  │               ServerStore (compte, trousseau)
│  ├─ Player/      PlaybackQueue (struct pure), PlayerService (@MainActor @Observable, AVPlayer),
│  │               AudioSessionManager, NowPlayingManager, RemoteCommandManager, SleepTimer, PlaybackSettings,
│  │               OfflineStore (AVAssetDownload), LiveActivityController
│  ├─ Radio/       radios en direct (voir EXTRAS.md)
│  ├─ Lyrics/      LyricsService (LRCLIB) + Lyrics (parseur LRC)
│  ├─ Storage/     SwiftData : FavoriteTrack, StoredPlaylist, PlaylistEntry (position), HistoryEntry, MeloSchema,
│  │               LibraryRepository
│  ├─ Import/      PlaylistImportParser (ImportSource, parseurs, TrackMatcher), PlaylistImporter + ImportViewModel,
│  │               MatchCache (actor), ImportBackgroundRunner
│  ├─ Images/      ImageLoader (actor, NSCache + URLCache), ArtworkPalette (couleur dominante)
│  └─ Appearance/  AppearanceSettings
├─ ViewModels/  Search, Player, Library, CollectionDetail, Home
├─ Views/       Components (Theme, ArtworkColor, TrackRow, CollectionHeader, CommonViews…), Player, Search,
│               Home (accueil et premier lancement), Library, Radio, Artist, Settings
├─ Support/     PreviewData, PlaylistTools (tri, filtre, export), ListeningRecap, Recommender
└─ Resources/   Info.plist, Melo.entitlements (groupe d'app), assets, traductions
MeloWidgets/    extension WidgetKit : widgets + Live Activity
Shared/         code commun app + extension (ActivityAttributes, intents, WidgetTrack)
```

Les sources sont emboîtées dans `AppEnvironment.live()` : `RadioAwareMusicSource` (radios en direct) → `LocalAwareMusicSource` (fichiers importés) → `ServerAwareMusicSource` (serveur personnel) → `YouTubeMusicSource`. Le préfixe de l'identifiant choisit : `radio.`, `local-`, `server.`, sinon YouTube.

### Design (18 thèmes complets)

Choix dans Réglages > Thème (`SkinPicker`). Un thème change les couleurs, les formes, la police, le fond, la scène du grand lecteur et la barre de lecture. Il y a 8 thèmes d'origine (`AppSkin`) et 10 thèmes signature (`SignatureArt`). L'utilisateur peut aussi créer les siens : voir [THEMES.md](THEMES.md).

**Thèmes d'origine**

| Thème | Univers | Grand lecteur | Barre de lecture |
|---|---|---|---|
| Vinyle (défaut) | bois, ambre, serif | disque qui tourne et bras | sillon et curseur |
| Affiche | papier, encre, condensé | pochette inclinée, ombre pleine | barre encrée |
| Arcade | néons, coins coupés, monospace | écran à lignes de balayage | segments LED |
| Aurore | verre, halos, police fine | pochette et halo coloré | onde |
| Hardtekk | marbre noir et blanc, rouge, police très étroite | pochette en noir et blanc devant un mot du titre géant (`ThemeHardtekk.swift`) | onde en points d'imprimerie |
| White Girl Music | pop des années 2000, rose vif, police arrondie | CD irisé, strass et nœud (`ThemeWhiteGirl.swift`) | tube de gloss |
| Disco | prune, or, serif | anneau de facettes qui tourne | lumières de piste |
| Lo-fi | vert sauge, pluie, monospace | cassette et ses bobines | bande magnétique |

**Thèmes signature** : Acid, Drift, Entrepôt, Vaporwave, Métal, Glitch, Manga, Jazz 60, Cathédrale et Estampe. Chacun est un `CustomTheme` tout prêt, fourni par `SignatureThemes.theme(_:)` et appliqué comme un thème personnalisé. Un appui long sur sa carte en fait une copie modifiable. Leurs univers sont décrits dans le [README](../README.md#thèmes-signature).

- `Models/AppSkin.swift` : toutes les valeurs d'un thème d'origine. Pour en ajouter un : un `case`, puis compléter les `switch` signalés par le compilateur.
- `ThemeStore` (observable) garde le thème actif ; `Palette`, `Font.melo` et `Theme.skin` le lisent. Ne jamais stocker ces valeurs dans un `static let`.
- `ThemeViews.swift` : fonds et emblèmes. `PlayerStage.swift` : scène et `ThemeScrubber`. Les 4 thèmes d'origine ajoutés ensuite sont dans `ThemeArtExtras.swift` et `PlayerStageExtras.swift`.
- `AppearanceSettings.apply(_:)` change de thème et remet le mode, l'accent, le fond du lecteur et les pochettes prévus pour lui. L'utilisateur peut ensuite les modifier.
- `ThemeTests` vérifie un contraste d'au moins 4,5 pour les textes, en clair et en sombre.
- Les widgets lisent le thème dans l'App Group (`SharedTheme`), toujours en version sombre.

### Premier lancement et réglages

- **Premier lancement** (`Views/Home/OnboardingView.swift`) : avertissement à accepter, puis 3 étapes (thème, import d'une playlist, premier titre). « Passer » ferme à tout moment après l'avertissement. `hasAcceptedDisclaimer` n'est enregistré qu'à la fin : si l'app est fermée avant, tout recommence. Ceux qui ont déjà accepté l'avertissement ne voient pas ces étapes.
- **Réglages** (`SettingsView`) : thème, icône, couleurs, lecture, hors ligne et données. Le reste est dans `AdvancedSettingsView` : détails de l'interface, retours haptiques, partage avec les widgets, correspondances d'import et réinitialisation de l'apparence.
- Un problème à corriger reste visible sur la page principale : c'est le cas du partage avec les widgets quand il n'est pas autorisé.

### Pages artiste

`ArtistView` : photo, auditeurs, titres populaires, albums, singles, vidéos, artistes similaires, à propos. Accès depuis la recherche, l'accueil, le nom de l'artiste dans le grand lecteur et le menu « Voir l'artiste ». Sans identifiant (historique), `ArtistViewModel` cherche l'artiste par son nom. « Tout voir » n'existe que pour les pages de discographie (`MPAD…`) et les titres populaires. Navigation commune : `.musicDestinations()`.

### Interface système

- **Barre d'onglets** (`App/RootView.swift`) : sur iOS 26.1 et plus, `TabView` avec l'API `Tab`, donc **Liquid Glass** natif. L'onglet Rechercher utilise `role: .search` (bulle de verre séparée à droite), la barre se réduit quand on fait défiler vers le bas (`tabBarMinimizeBehavior(.onScrollDown)`) et le mini-lecteur devient l'accessoire de verre au-dessus de la barre (`tabViewBottomAccessory(isEnabled:)`, vue `MiniPlayerAccessory`, version compacte quand la barre est réduite). Sur iOS 17 à 26.0, l'ancienne barre reste en place, avec `MiniPlayerView` épinglé au-dessus. Le seuil est 26.1 parce que `isEnabled:` n'existe pas en 26.0 (sans lui, une capsule vide resterait affichée sans lecture en cours).
- **Accueil** (`HomeView` + `HomeViewModel`) : construit à partir des écoutes, sans grille de genres. Il contient la carte « Reprendre » (dernier titre), les raccourcis (6 au maximum), « Tes artistes » (classement selon l'historique et les likes, artiste principal sans les « feat. » ; un appui lance un mix aléatoire de ses titres), « Parce que tu écoutes X » (recherche des titres des 2 artistes les plus écoutés, en excluant ceux déjà entendus, rechargée si le top change ou par un tirer-pour-rafraîchir), puis Incontournables, Récents et Playlists. Tant qu'il est vide, deux boutons proposent Rechercher et Importer. `BrowseGrid` sert encore dans l'onglet Rechercher.
- **Recommandations** (`RecommendationShelves`, logique pure dans `Support/Recommender.swift`) : « Pour toi », « Tes mixes » et « Artistes à découvrir ».
  - Jusqu'à 5 titres de départ, un par artiste : écoutes (poids divisé par deux toutes les deux semaines), likes et playlists.
  - La radio YouTube Music de chaque titre est lue en parallèle, puis les listes sont fusionnées. Un titre présent dans plusieurs radios remonte.
  - Les titres déjà écoutés, likés ou en playlist sont exclus, y compris sous un autre identifiant. Maximum 2 titres par artiste dans « Pour toi ».
  - Actualisation au plus toutes les 30 minutes, ou en tirant la page vers le bas. Le profil est calculé sur l'appareil ; seuls les identifiants des titres de départ sont envoyés à YouTube Music.
- Guide UI : skill `ui-ux-pro-max` (checklist `references/pro-rules.md`).

## Pièges connus (à lire avant de modifier)

1. **Environnement dans les fenêtres présentées** : toute `sheet`, `fullScreenCover` ou aperçu de `contextMenu` doit recevoir `.meloEnvironment(environment)`, sinon crash au premier `@Environment` manquant (bug réel, corrigé au commit `69baab1`, couvert par `UISmokeTests`). Idem pour les `#Preview`.
2. **Indentation irrégulière** dans beaucoup de fichiers : les outils de remplacement de texte exact échouent souvent. Relire la zone exacte avant d'éditer, ou réécrire le fichier entier.
3. **Processus de test bloqué** : si `xcodebuild test` répond « bundle identifier is being used by another running app », un ancien processus Melo attaché au débogueur tourne encore. `kill -9` ne suffit pas : faire Stop dans Xcode (`Cmd+.`) ou quitter Xcode.
4. **`pruneHistory`** : utiliser `fetchLimit` en ordre croissant ; `fetchOffset` sans limite supprimait tout l'historique.
5. **iPhone réel avec profil gratuit** : limite de 3 apps signées ; en libérer une pour installer Melo.
6. **HLS + `automaticallyWaitsToMinimizeStalling = false`** : un `play()` envoyé avant `.readyToPlay` est **ignoré** par AVPlayer. `PlayerService` le renvoie grâce à `playWhenReady`, et relance aussi la lecture après un seek. Sans ça, le morceau reste muet indéfiniment (bug vu en test).
7. **Politique de sécurité de la machine** : les commandes qui envoient un téléchargement dans `python3` via un pipe sont refusées. Il faut enregistrer d'abord dans un fichier, puis le lire.
8. **Tests lents** : `historyIsPrunedToStorageLimit` utilisait la vraie limite (20 000 écoutes, 6 min). Toujours passer une petite `historyStorageLimit` dans les tests.
9. Les URL de flux expirent (paramètre `expire`) : `StreamInfo` garde une marge de 5 min, `StreamURLCache` re-résout au besoin, `stream(for:forceRefresh:)` force une nouvelle résolution après une erreur de lecture.
10. **Tests bloqués au lancement** : « The test runner hung before establishing connection » ou « failed to launch » arrive par intermittence sur le simulateur iOS 27.3, avant le premier test (constaté aussi sur `7d45141`, avant les thèmes). Cause non trouvée ; relancer les tests.
11. **Identifiant ≠ identifiant YouTube** : un titre peut venir d'un fichier ou du serveur personnel. Utiliser `track.shareURL`, `isLocal`, `isOnServer` et `isDownloadable` (`Track+Share.swift`), jamais une adresse YouTube construite à la main.

## Notes InnerTube (YouTube Music)

- `POST https://music.youtube.com/youtubei/v1/{search|browse|music/get_search_suggestions}?prettyPrint=false`, client `WEB_REMIX` (version `1.20241211.01.00`).
- Pagination de recherche : `ctoken`, `continuation` et `type=next` dans l'URL.
- Paramètres de filtre :
  - titres `EgWKAQIIAWoMEA4QChADEAQQCRAF`
  - vidéos `EgWKAQIQAWoMEA4QChADEAQQCRAF`
  - albums `EgWKAQIYAWoMEA4QChADEAQQCRAF`
  - artistes `EgWKAQIgAWoMEA4QChADEAQQCRAF`
  - playlists `EgeKAQQoAEABagwQDhAKEAMQBBAJEAU=`
- Pages album/playlist : `musicResponsiveHeaderRenderer`. Les browse id de playlists sont préfixés `VL`.
- Si YouTube change le format, régénérer les fixtures et adapter `InnerTubeParser` (les tests le signaleront).

## Notes YouTubeKit (secours)

- `Stream` expose `url`, `fileExtension`, `bitrate`, `averageBitrate`, `isNativelyPlayable`, `availableAt`, `waitUntilAvailable()`. `itag.audioBitrate` est interne.
- Extraction `ExtractionMethod.local` uniquement (remote volontairement désactivé).
- Lent (~9 s par titre) : chaque extraction télécharge et exécute le player JS de YouTube (~2 Mo). Des PR en amont proposent de mettre en cache le solveur (alexeichhorn/YouTubeKit #137, #152). D'autres corrigent les cassures du player de fin 2026 (#154, #155, issue #157) : surveiller les versions > 0.4.12.

## Serveur personnel (Navidrome, Jellyfin)

Bibliothèque → **Mon serveur** (`ServerView`) : connexion, puis playlists, albums ajoutés récemment et recherche. Les titres du serveur se mettent dans les likes, les playlists et la file comme les autres.

| | Navidrome | Jellyfin |
|---|---|---|
| API | Subsonic 1.16.1 (convient aussi aux autres serveurs compatibles) | API Jellyfin |
| Secret gardé | MD5 du mot de passe et d'un sel | jeton d'accès |
| Lecture | fichier d'origine si AVPlayer sait le lire, sinon MP3 | fichier d'origine, sinon HLS en AAC (`universal`) |
| Radio | titres similaires (Last.fm sur le serveur), sinon au hasard | `InstantMix` |

- **Identifiants** : `server.` + identifiant du serveur (`ServerID`). Un identifiant YouTube ne contient jamais de point.
- **Pochettes** : stockées sous la forme `melo-server://cover?id=…`, et transformées en vraie adresse par `ImageLoader`. La vraie adresse contient le jeton, et les titres sont écrits dans l'historique et les sauvegardes : ne jamais la stocker.
- **Compte** : dans le trousseau de l'iPhone (`ServerStore`), jamais le mot de passe. `ServerConnection` le rend lisible hors du fil principal.
- **http ou https** : `http` seulement sur le réseau local (`NSAllowsLocalNetworking`), `https` obligatoire ailleurs. Sans préfixe tapé, `ServerAddress.normalize` choisit.
- **Limites** : un seul serveur à la fois, pas de téléchargement hors ligne (`AVAssetDownload` ne prend que du HLS), recherche séparée de celle de YouTube Music.
- Les tests automatiques utilisent des exemples de réponses écrits à la main. L'état des essais sur un vrai serveur est dans [TODO.md](../TODO.md).

## Performance de la lecture

### Mesures (Mac, déc. 2026, `StartupTimingTests`)

| Étape | Avant (YouTubeKit) | Maintenant (HLS VISIONOS) |
|---|---|---|
| Obtenir le flux | ~8-9 s | **0,12-0,4 s** |
| Appui → son (test AVPlayer) | ~10 s | **0,8-1,2 s** |
| Recherche + lecture complète (`playerReallyStartsPlaying`) | ~26 s | **2,5 s** |
| Seek au milieu du morceau | lent (reprise d'extraction possible) | **~0,9 s** |

### Comment ça marche

1. `InnerTubeStreamResolver` envoie `POST https://www.youtube.com/youtubei/v1/player` avec le client **`VISIONOS` 1.02** (constantes copiées de la table `INNERTUBE_CLIENTS` de yt-dlp, `REQUIRE_JS_PLAYER: False`). Aucun JavaScript à exécuter.
2. Il faut un **`visitorData`** anonyme (`POST /youtubei/v1/visitor_id`), sinon la réponse est `LOGIN_REQUIRED`. Il est mis en cache par `VisitorDataProvider` (actor) et préchargé au lancement (`warmUp`).
3. La réponse contient `hlsManifestUrl`. On télécharge le master et on donne à AVPlayer **uniquement la playlist audio** (groupe AAC-LC `mp4a.40.2` en priorité) : aucun segment vidéo n'est téléchargé.
4. En cas d'échec (`LOGIN_REQUIRED`, absence de HLS…), on réessaie une fois avec un nouveau `visitorData`, puis on passe à **YouTubeKit**.

### Ce qui a été testé et écarté

- Les URL progressives (`url` des `adaptiveFormats`) des clients VISIONOS et ANDROID_VR ne servent que le **premier Mo** (HTTP 403 ensuite) : inutilisables pour un morceau entier. Le projet WaveList documente le même comportement.
- ANDROID_VR : le PO token est parfois exigé, d'après yt-dlp et d'autres projets.
- Le client iOS exige un PO token depuis 2026 (403).

### Ressenti de vitesse

- Préchargement : les 5 premiers résultats de recherche, les 3 premiers titres d'un album ou d'une playlist, et les titres suivants de la file.
- Seek avec une tolérance de 0,5 s : AVPlayer saute au segment HLS le plus proche.
- Retour visuel immédiat : « CHARGEMENT » avec des points clignotants et une barre de balayage dans le mini-lecteur, pour qu'une attente ne ressemble jamais à un blocage.

### Risques

YouTube change régulièrement ses clients. Si `fastResolutionTiming` échoue :
- mettre à jour les constantes du client depuis yt-dlp (`yt_dlp/extractor/youtube/_base.py`, entrée `visionos`) ;
- sinon l'app retombe automatiquement sur YouTubeKit (lent mais fonctionnel).

## Import de playlists

Accès : Bibliothèque → **Importer**. Étapes : coller → analyse → recherche sur YouTube Music (progression en direct, 4 recherches en parallèle) → aperçu (cases à décocher, ✓ / ? / ×) → création d'une playlist locale, ou ajout à une playlist existante (sélecteur « Destination » ; les titres déjà présents sont ignorés et le bouton indique combien, via `LibraryRepository.addMissing`).

Dans l'aperçu, le bouton à droite de chaque ligne (loupe pour « ? » et « × », flèches pour « ✓ ») ouvre une feuille listant les candidats YouTube Music classés par score (`PlaylistImporter.candidates`), avec un champ pour une autre recherche ; le titre choisi passe en « ✓ » et est coché (`ImportViewModel.replace`).

| Source | Méthode | Limites |
|---|---|---|
| YouTube / YouTube Music | lien avec `list=` → `playlist(id:)` existant, pas de recherche nécessaire | playlists publiques ou non répertoriées |
| Spotify (playlist, album) | page `open.spotify.com/embed/{playlist|album}/{id}`, JSON `__NEXT_DATA__` → `props.pageProps.state.data.entity.trackList[]` (`title`, `subtitle` = artistes, `duration` en ms). **Format vérifié en déc. 2026** (fixture réelle réduite dans `MeloTests/Fixtures`) | **Aucune limite** : au-delà de 100, le jeton anonyme de l'embed + GraphQL interne `api-partner.spotify.com/pathfinder/v1/query` (`fetchPlaylist`, hash lu dans le bundle `web-player.*.js`, pagination par `offset`/`totalCount`) ; repli sur les 100 titres de l'embed si ça échoue (avertissement) ; mix personnels inaccessibles |
| Deezer | API publique `api.deezer.com/playlist/{id}` + `/tracks?limit=100&index=…` (pagination par `next`) ; liens courts `deezer.page.link` suivis ; ISRC lu | aucune limite (garde-fou à 10 000) |
| Apple Music (playlist, album) | page publique `music.apple.com/…`, JSON `<script id="serialized-server-data">` → sections `trackLockup` (`title`, `artistName`, `duration` en ms) | lien partagé publiquement ; format non officiel, **pas encore vérifié sur une vraie page** (test sur JSON synthétique) |
| SoundCloud (sets) | `client_id` public lu dans les scripts `a-v2.sndcdn.com/assets/*.js`, puis api-v2 `/resolve?url=…` ; titres incomplets complétés par `/tracks?ids=…` (50 par appel) ; ISRC lu dans `publisher_metadata` | sets publics ; non officiel, **pas encore vérifié en réseau réel** |
| Texte / CSV | une ligne par titre : `Artiste - Titre`, `Artiste – Titre`, `Artiste | Titre`, puces et numéros ignorés. CSV avec en-tête (export Exportify : `Track Name`, `Artist Name(s)`, `Duration (ms)`, `ISRC` ; séparateur `,` ou `;`) détecté automatiquement | — |

Correspondance (`TrackMatcher`) : normalisation (minuscules, accents, `(feat. …)`, `- Remastered…`), similarité de mots (Dice). Score = titre 55 % + artiste 30 % + durée 15 %. Seuil « sûr » : 0,7. Si la source fournit un ISRC (Deezer, SoundCloud, CSV), il est cherché d'abord sur YouTube Music ; le résultat n'est retenu que s'il atteint 0,7, sinon recherche classique « artiste titre ».

Projets consultés pour la méthode (aucun code copié, aucune dépendance ajoutée) : documentation de ScrapingBee/spotify-api, regi-lpf/s2y-spotify et rootscripts/riff sur la page embed Spotify et sa limite de 100 titres. Pour dépasser 100 titres, riff (PR #11), music-sync (PR #3) et downtify (PR #735) utilisent le jeton anonyme de la page embed avec l'endpoint GraphQL interne `pathfinder` et lisent le hash `fetchPlaylist` dans le bundle du web player : **implémenté en déc. 2026** (non officiel, peut casser ; repli automatique sur l'embed). YouTube : les playlists > 100 titres suivent les `continuationCommand` d'InnerTube (`browse` + `continuation`).

## Playlists locales

Menu « … » d'une playlist (`LocalPlaylistView`, logique pure dans `Support/PlaylistTools.swift`, testée par `PlaylistToolsTests`) :
- **Chercher** : champ de recherche sur titre, artiste et album (sans tenir compte des accents ni de la casse).
- **Trier** : ordre de la playlist, titre, artiste, durée (inconnue à la fin), ajout récent. Le tri est stable et ne modifie pas l'ordre enregistré. « Réorganiser » revient à l'ordre de la playlist et vide la recherche : le glisser-déposer n'est possible que dans cet ordre.
- **Retirer les doublons** : même identifiant, la première occurrence est gardée (`LibraryRepository.removeDuplicates`).
- **Exporter** (feuille de partage système, fichier temporaire) : texte `Artiste - Titre`, CSV (`Track Name`, `Artist Name(s)`, `Album Name`, `Duration (ms)`, `YouTube ID`) ou liens YouTube `watch_videos?video_ids=` (50 titres par lien, sans les fichiers locaux ni les titres du serveur). Les exports texte et CSV se réimportent tels quels dans Melo.

## Lecture avancée

- **Préchargement** (`PlayerService.preloadNext`) : 20 s avant la fin d'un titre, le flux du suivant est résolu et son `AVURLAsset` ouvert ; `start` le réutilise si le titre et l'URL n'ont pas changé. Toute modification de la file l'annule.
- **Minuterie de veille** (`SleepTimer`, menu « … » du grand lecteur) : durées proposées, durée libre, ou fin du titre (pause, puis passage au titre suivant sans le lancer). Le son baisse progressivement à la fin.
- **Vitesse** : de ×0,5 à ×2. La progression de la Live Activity avance encore à vitesse normale.
- **Normalisation et fondu** (`PlaybackSettings`, Réglages → Lecture) : gain = `10^(-dB/20)` à partir du `loudnessDb` de YouTube (ou `trackAbsoluteLoudnessLkfs - loudnessTargetLkfs` avec le client VISIONOS), appliqué seulement pour baisser les titres trop forts, avec un plancher à 0,25. Le fondu multiplie le volume au début et à la fin de chaque titre (au plus un tiers du titre de chaque côté), mis à jour toutes les 0,5 s. L'option « Superposer les deux titres », désactivée par défaut, fait chevaucher la fin d'un titre et le début du suivant.
- **Égaliseur et booster** : `MTAudioProcessingTap` (via `AVAudioMix`) n'est pas appelé pour les flux HLS, et `AVAudioEngine` ne lit pas de HLS. En streaming, quand un effet est actif, Melo télécharge donc les segments audio et les assemble dans un fichier `.aac`, lu comme un fichier ordinaire. Les téléchargements hors ligne sont aussi du HLS (`.movpkg`) et passent par ce même fichier, qui demande une connexion s'il n'est pas en cache. Détails et limites : [EXTRAS.md](EXTRAS.md#égaliseur-et-booster).
- **Paroles** (`LyricsService`, bouton bulle du grand lecteur) : LRCLIB `GET /api/get` (titre, artiste principal, durée ±2 s), puis `/api/search` avec le score de l'import. Titres nettoyés de « (Official Video) », « (Clip officiel) »… Paroles synchronisées (toucher une ligne fait un seek), sinon texte brut. Vérifié en réseau le 22/12/2026 (Daft Punk, One More Time : 200).
- **Radio** (« Lancer la radio » dans le menu d'un titre ou du grand lecteur, sauf pour les fichiers importés) : InnerTube `next` avec `playlistId = "RDAMVM" + videoId` (50 titres), lu par `InnerTubeParser.radio` (`playlistPanelVideoRenderer`). Le titre de départ joue tout de suite ; la suite remplace ce qui vient après (`PlaybackQueue.replaceUpcoming`). Fixture réelle réduite : `MeloTests/Fixtures/next_radio.json`.
- **Mode hors ligne** (`OfflineStore`) : `AVAssetDownloadURLSession` (session d'arrière-plan, 2 téléchargements à la fois), paquets `.movpkg` gérés par le système, chemin stocké relatif au dossier personnel (il change à chaque mise à jour). Le lecteur lit la copie locale en priorité. Icône ↓ sur les titres téléchargés. À essayer sur un iPhone : AVAssetDownload n'existe pas en mode « Designed for iPhone » sur Mac.
- **Refus du client InnerTube** : un 400/403 dont le corps parle de client/version ou de `FAILED_PRECONDITION` devient `MusicSourceError.clientRejected`, avec le message « Mets Melo à jour ». Pour la lecture, le résolveur rapide bascule alors sur YouTubeKit.

## Import : cache, synchronisation, arrière-plan

- **Cache des correspondances** (`MatchCache`, `Application Support/match-cache.json`, 20 000 entrées au plus) : clé « artiste|titre » normalisée ; seules les correspondances sûres (≥ 0,7) et les choix manuels sont gardés. Réglages → Avancé → « Oublier les correspondances d'import ».
- **Synchronisation** : une playlist importée depuis un lien garde ce lien (`StoredPlaylist.sourceLink`, migration SwiftData automatique). Menu « … » → « Synchroniser avec la source » : relit le lien et n'ajoute que les nouveaux titres.
- **Arrière-plan** (`ImportBackgroundRunner`) : `beginBackgroundTask` pendant la recherche (iOS accorde environ 30 s, parfois plus), puis notification locale « Import terminé » si l'app n'est plus au premier plan. Autorisation demandée au premier import.

## Récap, widgets, Live Activity

- **Récap d'écoute** (Bibliothèque → Récap) : `ListeningRecap.make` (7 jours, 30 jours, année, tout) donne le nombre d'écoutes, le temps estimé, les top titres et artistes (artiste principal), les écoutes par heure et la plus longue série de jours. L'historique garde jusqu'à 20 000 écoutes (`historyStorageLimit`, réglable dans les tests).
- **Cible `MeloWidgets`** (app extension, `MeloWidgets/`), code partagé avec l'app dans `Shared/NowPlayingShared.swift` (groupe d'app `group.org.francestudent.melo`) :
  - `NowPlayingWidget` : petit (pochette plein cadre), moyen (pochette, progression, commandes), grand (avec 3 titres récents), et écran verrouillé (rond, rectangle, ligne de texte).
  - `RecentsWidget` : 4 dernières pochettes, un toucher relance le titre.
  - `NowPlayingLiveActivity` : écran verrouillé et Dynamic Island, avec pochette, progression et précédent / lecture / suivant.
  - `WidgetDesign.swift` : couleurs, polices, formes et fonds des 8 thèmes d'origine. Les couleurs sont recopiées de l'app : les modifier aux deux endroits.
  - Pochettes : `LiveActivityController` les réduit à 400 px dans le groupe d'app (un widget ne télécharge pas d'image pendant son rendu) et supprime les anciennes. Mise à jour seulement sur un changement visible (titre, lecture/pause, écart > 2 s, pochette).
- ⚠️ **SideStore et groupes d'app** : SideStore lit les entitlements dans la signature de l'IPA, puis renomme le groupe en y ajoutant l'identifiant d'équipe. `build-ipa.sh` pose donc une signature ad hoc avec les entitlements, et `Shared/AppGroup.swift` lit le vrai nom du groupe dans `embedded.mobileprovision`. Ne jamais écrire le nom du groupe en dur ailleurs. État visible dans Réglages → Avancé → « Partage avec les widgets ».

## Conventions

- Commits petits, préfixés (`feat:`, `fix:`, `perf:`, `docs:`…), messages en français.
- Les commits `fd93844` (import) et `0c4adaa` (style) ne compilent qu'ensemble : l'écran d'import utilise des composants du style.
- Tout nouvel écran : un `#Preview` avec `.meloEnvironment(AppEnvironment.preview())` et une entrée dans `UISmokeTests`.
- Tout nouveau texte : une entrée dans le catalogue de traduction.
- Ce qui reste à faire est dans [`TODO.md`](../TODO.md), pas ici.
