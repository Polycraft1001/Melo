# Galerie de thèmes

Les thèmes de ce dossier s'affichent dans l'app : **Réglages > Thème > Mes thèmes > Galerie de thèmes**. L'app lit la branche `main`.

## Proposer un thème

1. Dans Melo, ouvre le menu **…** de ton thème, puis **Partager un fichier**.
2. Ajoute ce fichier `.json` dans ce dossier. Son nom : des lettres sans accent, des chiffres et des tirets (`mon-theme.json`).
3. Ajoute une ligne dans `index.json`, avec le nom du fichier et ton pseudo.
4. Ouvre une pull request.

Les tests vérifient que chaque thème de `index.json` peut être lu. L'app corrige les couleurs trop peu contrastées.
