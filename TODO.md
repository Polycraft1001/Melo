# À faire

Ce qui existe déjà est décrit dans le [README](README.md#fonctionnalités). Les numéros sont conservés d'une version à l'autre de cette liste.

**Priorité** : 🔴 haute · 🟠 moyenne · 🟢 plus tard
**Effort** : S (petit) · M (moyen) · L (gros chantier)

## À essayer sur iPhone

- [ ] 51. 🔴 S : essayer la vitesse de lecture et le fondu enchaîné avec chevauchement
- [ ] 52. 🔴 S : essayer l'éditeur de thèmes et le partage par fichier ou QR code
- [ ] 53. 🔴 S : essayer l'interface en anglais (app, widgets et autorisations)
- [ ] 54. 🔴 M : essayer « Mon serveur » avec un vrai serveur Navidrome ou Jellyfin

## Corrections

- [ ] 55. 🔴 S : prévenir l'utilisateur quand la base ne s'ouvre pas et que l'app passe en mémoire (`AppEnvironment.live()`)

## Radios en direct

- [ ] 56. 🟠 M : onglet « En direct » avec recherche de stations par pays ou par genre ([Radio Browser](https://www.radio-browser.info)), flux `https` en MP3, AAC ou HLS, message si une station ne répond pas
- [ ] 57. 🟠 S : lecteur adapté au direct (badge « EN DIRECT », pas de barre de progression ni de paroles, minuterie de veille)
- [ ] 58. 🟢 S : stations favorites et suggestions selon le thème (hardstyle avec Hardtekk, années 2000 avec White Girl Music)

## Nouvelles idées

- [ ] 59. 🟠 L : galerie de thèmes (dossier sur GitHub, écran dans l'app pour les parcourir et les installer)
- [ ] 60. 🟢 M : blind test à partir des playlists (un extrait, 4 réponses)
- [ ] 61. 🟠 M : « Wrapped » de fin d'année, en pages animées dans le style du thème
- [ ] 62. 🟢 M : scrobbling ListenBrainz ou Last.fm

## Communication

- [ ] 48. 🔴 S : captures d'écran et GIF des thèmes dans le README et dans `source.json`
- [ ] 63. 🟠 S : publier le post sur r/sideloaded, après les essais et les captures

## Plus tard

- [ ] 17. 🟢 L : égaliseur pour les titres téléchargés seulement (impossible en HLS direct, voir la doc technique). Attention : les téléchargements sont aussi du HLS (`.movpkg`) ; seuls les fichiers importés s'y prêtent sans changer le format de téléchargement
- [ ] 46. 🟢 L : CarPlay (demande une autorisation d'Apple, difficile à obtenir avec SideStore)

## Ordre conseillé

1. **Avant tout** : 51 à 54, puis 55
2. **Ensuite** : 48 et 63
3. **Prochaine version** : 56 et 57
