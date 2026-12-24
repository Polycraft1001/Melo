# Thèmes personnalisés

[← Documentation technique](DEVELOPPEMENT.md)

## Règle de base

Les 8 thèmes d'origine sont décrits dans `Melo/Models/AppSkin.swift` et ne sont **jamais modifiés** par l'éditeur. Un thème perso (`CustomTheme`) est une copie séparée, créée à partir de l'un d'eux. `CustomThemeTests.originalThemesAreUntouched` le vérifie.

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
- L'icône de l'app est celle du thème d'origine choisi comme emblème : iOS n'accepte que les icônes incluses dans l'app.
