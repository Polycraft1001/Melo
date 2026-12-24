# Thèmes personnalisés

[← Documentation technique](DEVELOPPEMENT.md)

## Règle de base

Les 8 thèmes d'origine sont décrits dans `Melo/Models/AppSkin.swift` et ne sont **jamais modifiés** par l'éditeur. Un thème perso (`CustomTheme`) est une copie séparée, créée à partir de l'un d'eux. `CustomThemeTests.originalThemesAreUntouched` le vérifie.

## Thèmes signature

Acid, Drift, Entrepôt, Vaporwave, Métal, Glitch, Manga, Jazz 60, Cathédrale et Estampe. Ce sont des `CustomTheme` fournis avec l'app, avec un identifiant fixe. Ils ne sont pas enregistrés dans « Mes thèmes » ; un appui long sur leur carte en fait une copie modifiable.

| Fichier | Rôle |
|---|---|
| `Models/SignatureArt.swift` | liste, noms, mot géant, taille de la pochette |
| `Models/SignatureThemes.swift` | couleurs, polices et formes |
| `Views/Components/ThemeSignature.swift` | scènes du lecteur, emblèmes et fonds |
| `Views/Components/SignatureDrawings.swift` | dessins partagés |

- Les valeurs de `SignatureArt` existent aussi dans `ThemeStageKind` et `ThemeBackdropKind`, avec le même nom : l'éditeur les propose donc comme scène et comme fond.
- Pour en ajouter un : un `case` dans ces trois listes, puis compléter les `switch` signalés par le compilateur.
- Ne jamais changer un identifiant ni un nom de `case`.

## Fonctionnement

| Fichier | Rôle |
|---|---|
| `Models/CustomTheme.swift` | valeurs d'un thème perso, copie d'un thème d'origine, lecture et écriture |
| `Models/ThemeParts.swift` | choix proposés : fonds, scènes, barres de lecture, repères, polices |
| `Models/ThemeLook.swift` | ce que lisent les vues (`Theme.skin`), pour un thème d'origine ou perso |
| `Models/ThemeColorTools.swift` | contraste et mélange de couleurs |
| `Services/Appearance/ThemeSharing.swift` | fichier, lien `melo://theme` et QR code |
| `Views/Settings/CustomThemesView.swift`, `ThemeEditorView.swift` | écrans |
| `Shared/SharedCustomTheme.swift` | couleurs envoyées aux widgets |

- `AppearanceSettings.preview(_:)` montre un brouillon sans l'enregistrer ; `endPreview()` remet le thème actif.
- Les thèmes sont enregistrés sous une clé `appearance.`, donc ils font partie de la sauvegarde complète.
- Ne jamais renommer un `case` de `ThemeParts.swift` : les thèmes déjà partagés perdraient ce choix.
- Pour ajouter un réglage : une propriété avec une valeur par défaut dans `CustomTheme`, sa clé, sa ligne dans `init(from:)`, ses limites dans `sanitized()`, puis `ThemeLook`.

## Limites

- Le changement automatique selon l'heure ne propose que les thèmes d'origine.
- L'icône de l'app est celle du thème d'origine choisi comme emblème : iOS n'accepte que les icônes incluses dans l'app. Les thèmes signature n'ont donc pas encore leur propre icône, et leurs widgets reprennent les dessins d'un thème d'origine avec leurs couleurs.
