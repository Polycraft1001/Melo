# Melo

App iOS (SwiftUI) de streaming musical : recherche et lecture directe depuis YouTube / YouTube Music, **sans téléchargement ni API officielle**. Successeur amélioré de « Muse ».

> Melo n'est pas affilié à YouTube, YouTube Music ni Google. Les contenus appartiennent à leurs ayants droit respectifs. (`AppInfo.disclaimer`)

⚠️ **Projet personnel.** La règle App Store 5.2.3, les règles AdMob et les CGU de YouTube rendent une publication publique risquée. Toute publicité future doit passer par un protocole `AdProvider` (pas encore écrit).

---

## Stack

- Swift 5.9+ (projet en mode Swift 5, **vérification complète de la concurrence**), iOS 17 minimum, iPhone uniquement.
- SwiftUI, MVVM avec `@Observable`, AVPlayer, MediaPlayer (Now Playing, commandes à distance), SwiftData.
- Dépendance SPM unique : [`alexeichhorn/YouTubeKit`](https://github.com/alexeichhorn/YouTubeKit) (`minorVersion 0.4.12`) pour extraire les URL de flux.
- Code en anglais, textes de l'interface en français (prêts pour la traduction, langues fr/en déclarées dans `Info.plist`).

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

## Tests

Swift Testing. **Aucun simulateur iOS n'est installé** sur la machine de dev : les tests tournent sur le Mac (Apple Silicon) en mode « Designed for iPhone ».

```sh
xcodebuild test -project Melo.xcodeproj -scheme Melo \
  -destination 'id=<ID-du-Mac>' \
  -clonedSourcePackagesDirPath .build/spm -allowProvisioningUpdates
```

- `<ID-du-Mac>` : voir `xcodebuild -showdestinations -scheme Melo` (destination « My Mac (Designed for iPhone) »).
- Tests réseau réels (désactivés par défaut) : préfixer par `TEST_RUNNER_MELO_LIVE_TESTS=1`.
- Cibler une fonction : `"-only-testing:MeloTests/Suite/fonction()"` (parenthèses obligatoires).

| Suite | Contenu |
|---|---|
| `ModelTests` | modèles, formatage des durées, `StreamInfo` (expiration) |
| `InnerTubeParserTests` | parsing sur fixtures réelles (`MeloTests/Fixtures`, recherche « daft punk » fr/FR) |
| `StreamURLCacheTests` | cache d'URL (actor) : expiration, requêtes concurrentes partagées, éviction |
| `PlaybackQueueTests` | file de lecture pure (shuffle, repeat, lire ensuite, déplacement) |
| `LibraryRepositoryTests` | SwiftData en mémoire (favoris, playlists, historique, réglages) |
| `UISmokeTests` | chaque écran se rend sans crash ; lancer une lecture depuis la racine ne crashe pas |
| `LiveMusicSourceTests` | *(réseau)* recherche réelle + `playerReallyStartsPlaying` |
| `StartupTimingTests` | *(réseau)* mesure du temps de résolution d'un flux |

État au commit `49cf93a` : 57 tests hors réseau OK ; tests réseau OK.

## Architecture

```
Melo/
├─ App/     MeloApp, AppEnvironment (conteneur de dépendances .live()/.preview()), RootView (TabView 4 onglets,
│    mini-lecteur en safeAreaInset, lecteur en fullScreenCover, extension .meloEnvironment(env))
├─ Models/  Track, Artist, Album, Playlist, SearchCategory, SearchResult/SearchItem, StreamInfo, RepeatMode,
│    AppearanceOptions (thème, accent, fonds, coins, densité…), BrowseCategory (tuiles de genres)
├─ Services/
│  ├─ MusicSource/ MusicSourceService (protocole), YouTubeMusicSource, InnerTubeClient, InnerTubeParser, JSONNode,
│  │        StreamResolver (YouTubeKit), StreamURLCache (actor), MusicSourceError, MockMusicSource
│  ├─ Player/      PlaybackQueue (struct pure), PlayerService (@MainActor @Observable, AVPlayer),
│  │ AudioSessionManager, NowPlayingManager, RemoteCommandManager
│  ├─ Storage/     SwiftData : FavoriteTrack, StoredPlaylist, PlaylistEntry (position), HistoryEntry, MeloSchema,
│  │ LibraryRepository
│  ├─ Images/      ImageLoader (actor, NSCache + URLCache), ArtworkPalette (couleur dominante)
│  └─ Appearance/  AppearanceSettings
├─ ViewModels/     Search, Player, Library, CollectionDetail, Home
├─ Views/          Components (Theme, ArtworkColor, TrackRow, CollectionHeader, CommonViews…), Player, Search,
│    Home, Library, Settings
├─ Support/        PreviewData
└─ Resources/      Info.plist, assets
```

### Design (refonte « style Spotify »)

- `Views/Components/Theme.swift` : `Palette` (fond `#121212`, surface `#1E1E1E`, élevé `#2A2A2A`, texte secondaire `#B3B3B3`), `Color(hex:)`, `Color(light:dark:)`, modificateurs `.meloListStyle()` et `.meloRow()`.
- Par défaut : thème sombre, accent vert `#1DB954`, fond du lecteur en dégradé.
- Composants : `TrackRow` (pochette carrée, badge E, menu « … »), `CollectionHeader` + `BigPlayButton`, `Chip`, `ArtworkCard` (option `circular`), `BrowseGrid`, `ArtworkGradientBackground`, `LikedArtwork`, `HistoryArtwork`.
- Guide UI : skill `ui-ux-pro-max` (checklist `references/pro-rules.md`).

## Pièges connus (à lire avant de modifier)

1. **Environnement dans les fenêtres présentées** : toute `sheet`, `fullScreenCover` ou aperçu de `contextMenu` doit recevoir `.meloEnvironment(environment)`, sinon crash au premier `@Environment` manquant (bug réel, corrigé au commit `69baab1`, couvert par `UISmokeTests`). Idem pour les `#Preview`.
2. **Indentation irrégulière** dans beaucoup de fichiers : les outils de remplacement de texte exact échouent souvent. Relire la zone exacte avant d'éditer, ou réécrire le fichier entier.
3. **Processus de test bloqué** : si `xcodebuild test` répond « bundle identifier is being used by another running app », un ancien processus Melo attaché au débogueur tourne encore. `kill -9` ne suffit pas : faire Stop dans Xcode (`Cmd+.`) ou quitter Xcode.
4. **`pruneHistory`** : utiliser `fetchLimit` en ordre croissant ; `fetchOffset` sans limite supprimait tout l'historique.
5. **iPhone réel avec profil gratuit** : limite de 3 apps signées ; en libérer une pour installer Melo.
6. Les URL de flux expirent (paramètre `expire`) : `StreamInfo` garde une marge de 5 min, `StreamURLCache` re-résout au besoin, `stream(for:forceRefresh:)` force une nouvelle résolution après une erreur de lecture.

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

## Notes YouTubeKit

- `Stream` expose `url`, `fileExtension`, `bitrate`, `averageBitrate`, `isNativelyPlayable`, `availableAt`, `waitUntilAvailable()`. `itag.audioBitrate` est interne.
- Extraction `ExtractionMethod.local` uniquement (remote volontairement désactivé).
- `availableAt` ≈ durée de la pub pré-roll : on **n'attend pas** par défaut (`StreamResolver.resolve(trackID:honorAvailability:)`), sauf lors d'un rafraîchissement forcé.

## Performance du démarrage

Mesure (`StartupTimingTests`, Mac, connexion de dev) : **~8 s pour résoudre un flux** avec YouTubeKit, warm-up compris ; une fois l'URL obtenue, le serveur répond immédiatement (HTTP 206). Le goulot est donc l'**extraction YouTubeKit**, pas `availableAt` ni AVPlayer.

Ce qui est en place pour le masquer :
- warm-up au lancement (`MeloApp` → `player.warmUp()`) ;
- préchargement des 2 premiers résultats de recherche et des titres suivants de la file (`prefetchUpcoming()`, 2 en parallèle max) ;
- `AVURLAsset` sans durée précise, `automaticallyWaitsToMinimizeStalling = false` pendant les 5 premières secondes.

Pistes : identifier l'étape lente de YouTubeKit (téléchargement du player JS, déchiffrement de signature), mettre en cache le player JS entre deux résolutions, ou résoudre via un autre client InnerTube (ex. client iOS/Android qui renvoie des URL directes).

## Feuille de route

- [ ] Finir la refonte : `MiniPlayerView` (carte colorée), `FullPlayerView` (dégradé de la pochette), `LibraryView` (chips + « Titres likés »), `FavoritesView`, `LocalPlaylistView`, `HistoryView`, `SettingsView`, `QueueView`
- [ ] Accélérer la résolution des flux (voir ci-dessus)
- [ ] Import de playlists : lien YouTube/YouTube Music (`playlist(id:)`), Deezer (`api.deezer.com/playlist/{id}/tracks`), Spotify (page embed + `__NEXT_DATA__`, **format non vérifié**), liste texte « Artiste – Titre » ; écran de prévisualisation des correspondances avant enregistrement
- [ ] Personnalisation : approche à redéfinir (thèmes complets ? accueil réorganisable ?)
- [ ] Pages artiste
- [ ] V2 : paroles, recommandations, minuterie de veille, égaliseur, fondu enchaîné, widgets + Live Activity, CarPlay, bannières pub via `AdProvider`

## Conventions

- Commits petits, préfixés (`feat:`, `fix:`, `perf:`, `docs:`…), messages en français.
- Tout nouvel écran : un `#Preview` avec `.meloEnvironment(AppEnvironment.preview())` et une entrée dans `UISmokeTests`.
