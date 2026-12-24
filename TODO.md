# À faire

50 améliorations et fonctionnalités pour Melo. Ce qui existe déjà est décrit dans le [README](README.md#fonctionnalités).

**Priorité** : 🔴 haute · 🟠 moyenne · 🟢 plus tard
**Effort** : S (petit) · M (moyen) · L (gros chantier)

⚠️ Les points 49 et 50 sont écrits, mais **pas encore essayés** : ni sur iPhone, ni avec un vrai serveur. Les points 15, 16, 39 et 40 compilent, et restent à essayer sur iPhone.

## Corrections et finitions

- [x] 1. 🔴 S : corriger le texte d'import qui annonce « 100 premiers titres » pour Spotify, alors que la suite est lue
- [x] 2. 🔴 S : citer Apple Music et SoundCloud dans les textes de l'import et de la bibliothèque vide
- [x] 3. 🔴 S : corriger les textes qui disent que Melo ne télécharge aucun fichier audio, faux depuis le mode hors ligne
- [x] 4. 🔴 S : demander confirmation avant de supprimer une playlist depuis la bibliothèque (balayage et appui long)
- [x] 5. 🔴 S : pouvoir annuler un téléchargement en cours, même si aucun titre de la playlist n'est encore téléchargé
- [x] 6. 🟠 S : vider aussi le cache disque des images, pas seulement la mémoire
- [x] 7. 🟠 S : retirer les mentions dépassées de `docs/DEVELOPPEMENT.md` (« non testé », recommandations « à faire »)

## Lecture

- [x] 8. 🔴 M : reprise complète à la réouverture (titre, position et file d'attente)
- [x] 9. 🟠 S : bouton « Vider la file »
- [x] 10. 🟠 S : enregistrer la file d'attente comme playlist
- [x] 11. 🟠 S : annuler un retrait de la file
- [x] 12. 🟠 S : liker un titre depuis l'écran verrouillé (`likeCommand`)
- [x] 13. 🟠 S : durée libre pour la minuterie de veille
- [x] 14. 🟠 S : baisser le son progressivement à la fin de la minuterie
- [x] 15. 🟢 S : vitesse de lecture réglable (×0,5 à ×2 ; la progression de la Live Activity avance encore à vitesse normale)
- [x] 16. 🟢 L : vrai fondu enchaîné, avec chevauchement des deux titres (option « Superposer les deux titres », désactivée par défaut)
- [ ] 17. 🟢 L : égaliseur pour les titres téléchargés seulement (impossible en HLS direct, voir la doc technique). Attention : les téléchargements sont aussi du HLS (`.movpkg`) ; seuls les fichiers importés s'y prêtent sans changer le format de téléchargement

## Hors ligne

- [x] 18. 🔴 S : afficher l'espace utilisé dans les réglages (`OfflineStore.diskUsage()` existe déjà)
- [x] 19. 🔴 S : bouton « Supprimer tous les téléchargements » (`OfflineStore.removeAll()` existe déjà)
- [x] 20. 🔴 M : option « Télécharger en Wi-Fi seulement »
- [x] 21. 🔴 S : télécharger un titre seul depuis son menu
- [x] 22. 🟠 S : télécharger un album ou tous les titres likés
- [x] 23. 🟠 M : écran des téléchargements (en cours, en échec, relancer, trier par taille)
- [x] 24. 🟠 M : téléchargement automatique des nouveaux titres d'une playlist choisie
- [x] 25. 🟠 S : filtre « Téléchargés » dans les playlists et les titres likés
- [x] 26. 🟢 M : enregistrer les paroles avec le titre téléchargé

## Bibliothèque et playlists

- [x] 27. 🔴 M : sauvegarde et restauration complètes dans un fichier (playlists, likes, historique, réglages)
- [x] 28. 🔴 L : lecture de fichiers locaux (MP3, M4A, FLAC) depuis l'app Fichiers (sans pochette)
- [x] 29. 🟠 M : sélection multiple de titres (ajouter, retirer, télécharger)
- [x] 30. 🟠 S : épingler des playlists en haut de la bibliothèque
- [x] 31. 🟠 S : trier la liste des playlists (nom, date, nombre de titres)
- [x] 32. 🟠 M : image et description personnalisées pour une playlist
- [x] 33. 🟠 M : playlists intelligentes (les plus écoutés, jamais écoutés, likés ce mois-ci)
- [x] 34. 🟢 M : dossiers de playlists

## Découverte et récap

- [x] 35. 🟠 M : suivre un artiste et afficher ses nouvelles sorties sur l'accueil
- [x] 36. 🟠 S : bouton « Ne plus recommander » pour un titre ou un artiste
- [x] 37. 🟠 M : image du récap à partager, dans le style du thème actif
- [x] 38. 🟢 S : comparer le récap avec la période précédente

## Thèmes et interface

- [x] 39. 🟠 L : éditeur de thèmes (couleurs, formes, police, fond, scène, barre de lecture), voir [docs/THEMES.md](docs/THEMES.md)
- [x] 40. 🟠 M : partager un thème par fichier ou QR code
- [x] 41. 🟢 M : thème automatique selon l'heure ou la playlist (fait selon l'heure)
- [x] 42. 🟢 S : taille du texte réglable dans les paroles
- [x] 43. 🟢 M : image des paroles à partager, limitée à un court extrait

## Intégration iOS

- [x] 44. 🟠 M : actions Siri et Raccourcis pour lancer une playlist, les titres likés ou une radio
- [x] 45. 🟢 M : bouton lecture/pause dans le centre de contrôle (iOS 18 et plus)
- [ ] 46. 🟢 L : CarPlay (demande une autorisation d'Apple, difficile à obtenir avec SideStore)

## Qualité et projet

- [x] 47. 🔴 M : compilation et tests automatiques à chaque push (GitHub Actions, `.github/workflows/swift.yml`)
- [ ] 48. 🔴 S : captures d'écran et GIF des thèmes dans le README et dans `source.json`
- [x] 49. 🟠 M : traduire l'interface en anglais (app, widgets et autorisations ; les phrases Siri restent en français)
- [x] 50. 🟢 L : source Jellyfin ou Navidrome, via `MusicSourceService` (les deux, dans Bibliothèque > Mon serveur ; sans téléchargement hors ligne)

## Ordre conseillé

1. **Avant tout** : essayer sur iPhone les points 15, 16, 39, 40, 49 et 50 (ce dernier avec un vrai serveur)
2. **Prochaine version** : 48
3. **Plus tard** : 17, puis 46 si Apple donne l'autorisation
