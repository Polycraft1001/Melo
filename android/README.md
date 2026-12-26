# Melo pour Android

Version Android de Melo : Kotlin, Jetpack Compose et Media3. Android 8.0 (API 26) ou plus récent.

## Ce qui manque par rapport à l'iPhone

Comparaison avec Melo 0.8.0 sur iPhone. Cocher une ligne quand la fonction arrive sur Android.

### Accueil et découverte

- [ ] Premier lancement guidé : choisir un thème, importer une playlist, lancer un titre
- [ ] Page d'accueil : carte « Reprendre », raccourcis, écoutes récentes, titres et artistes les plus écoutés
- [ ] Recommandations : « Pour toi », « Tes mix », « Artistes à découvrir », « Parce que tu écoutes… »
- [ ] Mix aléatoire d'un artiste
- [ ] Artistes suivis et leurs nouvelles sorties
- [ ] « Ne plus recommander » un titre ou un artiste

### Recherche

- [ ] Suggestions pendant la saisie et recherches récentes
- [ ] Filtres : tout, artistes, albums, playlists (Android n'a que titres et vidéos)
- [ ] 12 genres et ambiances à parcourir
- [ ] Pages artiste : titres populaires, albums, singles, vidéos, artistes similaires, biographie
- [ ] Pages album et playlist : lire, ajouter à la file, enregistrer dans une playlist

### Radios en direct

- [ ] Stations du monde entier (Radio Browser), par pays, genre ou nom
- [ ] Stations favorites et genres proposés selon le thème
- [ ] Lecteur adapté au direct

### Lecture

- [ ] Reprise du titre, de la position et de la file à la réouverture
- [ ] Réorganiser la file par glisser-déposer, la vider, l'enregistrer comme playlist, annuler un retrait
- [ ] Radio à partir d'un titre
- [ ] Paroles synchronisées (LRCLIB) en plein écran, texte simple, taille réglable, extrait à partager en image
- [ ] Clips vidéo dans le grand lecteur
- [ ] Minuterie de veille : durées prédéfinies ou libre, fin du titre
- [ ] Vitesse de lecture de ×0,5 à ×2
- [ ] Fondu entre les titres, de 0 à 12 s, avec ou sans superposition
- [ ] Normalisation du volume
- [ ] Gestes : glisser la pochette pour changer de titre, glisser vers le bas pour fermer
- [ ] Partage du lien YouTube Music d'un titre
- [ ] Like depuis l'écran verrouillé

### Son et visualiseur

- [ ] Égaliseur 5 bandes et ses préréglages
- [ ] Booster : renfort du kick et de la puissance
- [ ] Visualiseur dessiné selon le thème et mode rave à l'horizontale

### Bibliothèque et playlists

- [ ] Filtre dans les titres likés
- [ ] Playlists intelligentes : les plus écoutés, jamais écoutés, likés ce mois-ci
- [ ] Dossiers, épingles et tri des playlists
- [ ] Image et description d'une playlist
- [ ] Recherche et tri dans une playlist
- [ ] Réorganiser une playlist par glisser-déposer (Android a « Monter » et « Descendre » dans le menu)
- [ ] Sélection de plusieurs titres à la fois
- [ ] Suppression des doublons
- [ ] Export en texte, CSV ou liens YouTube
- [ ] Lecture de fichiers audio personnels (MP3, M4A, FLAC)
- [ ] Sauvegarde et restauration de la bibliothèque dans un fichier
- [ ] Blind test à partir des playlists

### Mon serveur

- [ ] Connexion à Navidrome, à un serveur compatible Subsonic ou à Jellyfin
- [ ] Playlists, albums récents et recherche dans la collection
- [ ] Titres du serveur à liker et à mélanger dans les playlists

### Hors ligne

- [ ] Icône sur les titres téléchargés dans les listes
- [ ] Supprimer en une fois les téléchargements d'une playlist, ou tous les téléchargements
- [ ] Téléchargement automatique des nouveaux titres d'une playlist
- [ ] Paroles enregistrées avec les titres téléchargés

### Import de playlists

- [ ] Remplacer à la main une correspondance
- [ ] Ajouter à une playlist existante, sans doublon
- [ ] Synchroniser avec la playlist d'origine
- [ ] Correspondances mémorisées pour réimporter plus vite
- [ ] Import qui continue en arrière-plan, avec une notification à la fin

### Récap d'écoute

- [ ] Récap sur 7 jours, 30 jours, l'année ou depuis le début : top 5, temps d'écoute, heures, série de jours
- [ ] Comparaison avec la période précédente
- [ ] Rétrospective de l'année en pages animées, partageable en image
- [ ] Envoi des écoutes à ListenBrainz

### Thèmes et réglages

> Pour l'instant, **Hardtekk** est le seul thème prévu sur Android. Les autres viendront peut-être plus tard.

- [ ] Thème **Hardtekk**
- [ ] Plus tard : les 16 autres thèmes et le choix du thème (Android n'a que Vinyle, dans une version simplifiée)
- [ ] Éditeur de thèmes
- [ ] Partage d'un thème par fichier, lien ou QR code, et galerie de thèmes
- [ ] Thème automatique selon l'heure
- [ ] Les 9 icônes d'app, qui peuvent suivre le thème
- [ ] Choix du mode clair ou sombre (Android suit le téléphone) et de la couleur d'accent
- [ ] Fond du lecteur, forme des pochettes, densité des listes, mini-lecteur flottant ou ancré
- [ ] Fonds animés et retours haptiques
- [ ] Page de réglages, vidage du cache des images, page « À propos »

### Widgets et système

- [ ] Widget « En cours de lecture », en plusieurs tailles
- [ ] Widget « Écoutés récemment »
- [ ] Équivalent des actions Siri et Raccourcis : lire les titres likés, lire une playlist, lancer une radio
- [ ] Bouton lecture/pause dans les réglages rapides, équivalent de celui du centre de contrôle

### Propre à l'iPhone

Ces fonctions n'ont pas d'équivalent direct sur Android : AirPlay, Dynamic Island et Live Activity, Liquid Glass.

## Compiler

Il faut un JDK 21 ou plus récent et le SDK Android avec la plateforme 37.2. Gradle utilise Java 25 et le télécharge au besoin.

```bash
cd android
export JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home
export ANDROID_HOME="$HOME/Library/Android/sdk"
./gradlew testDebugUnitTest assembleDebug
```

APK : `app/build/outputs/apk/debug/app-debug.apk`. Pour l'installer sur un téléphone branché :

```bash
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

`MELO_LIVE=1` active aussi `LiveTest`, qui interroge YouTube, Spotify et Deezer.

## Organisation

- `data/` : recherche YouTube Music, flux audio (HLS), base de données Room et import de playlists
- `offline/` : téléchargements et lecture hors ligne
- `playback/` : service de lecture en arrière-plan, file d'attente, ordre aléatoire
- `ui/` : écrans et thème Vinyle

Les tests du parseur utilisent les réponses de `MeloTests/Fixtures`, partagées avec l'app iOS.

`app/schemas/` contient le schéma de la base : à garder dans Git pour les futures migrations.

## GitHub Actions

`.github/workflows/android.yml` lance les tests et lint, puis compile l'APK à chaque push qui touche `android/`. L'APK se télécharge dans l'onglet Actions, en bas de la page d'une exécution (`melo-android-debug`).

## Publier une version

1. Changer `appVersion` dans `app/build.gradle.kts` et pousser le commit.
2. Pousser le tag du même numéro : `git tag android-v0.2.0 && git push origin android-v0.2.0`.

`.github/workflows/android-release.yml` lance les tests, signe l'APK et le publie dans les releases GitHub. La release est une préversion, pour que celle de l'iPhone reste la dernière version du dépôt.

La clé de signature n'est pas dans Git. Elle se trouve dans `~/.melo-android/` et dans les secrets GitHub `MELO_KEYSTORE_BASE64` et `MELO_KEYSTORE_PASSWORD`. **Si elle est perdue, les apps installées ne pourront plus être mises à jour.**

Pour signer en local, avant `./gradlew assembleRelease` :

```bash
export MELO_KEYSTORE="$HOME/.melo-android/melo-release.p12"
export MELO_KEYSTORE_PASSWORD="$(cat ~/.melo-android/password.txt)"
```
