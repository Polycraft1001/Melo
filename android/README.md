# Melo pour Android

Version Android de Melo : Kotlin, Jetpack Compose et Media3. Android 8.0 (API 26) ou plus récent.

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
